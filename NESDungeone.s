;*****************************************************************
; Main Game File
;*****************************************************************

.include "NESLib.inc"
.include "Player.inc"
.include "Enemy.inc"
.import enemy_player_coll_check
.import enemy_fb_coll_check

.export add_score
.export main
.export update_room_hud
;*****************************************************************
; Import both the background and sprite character sets
;*****************************************************************

.segment "ZEROPAGE"
nam_ptr: .res 2
current_level: .res 1
game_state:    .res 1
hud_dirty: .res 1
score:     .res 4       ; [0]=thousands [1]=hundreds [2]=tens [3]=ones, each 0-9
room:      .res 2 		;[0]=tens [1]=ones

STATE_TITLE    = 0
STATE_PLAYING  = 1
STATE_PAUSED   = 2
STATE_END      = 3
STATE_GAMEOVER = 4

.segment "TILES"
.incbin "main.chr"

;*****************************************************************
; Main application logic section includes the game loop
;*****************************************************************
.segment "CODE"
.proc main
	; main application - rendering is currently off

    ; intialize audio engine
    lda #0  ;region seclect
    ldx #<music_data_
    ldy #>music_data_
    jsr famistudio_init

    ldx #<sounds
    ldy #>sounds
    jsr famistudio_sfx_init

    lda #0
    jsr famistudio_music_play

	; initialize palette table
	ldx #0
paletteloop:
	lda default_palette, x
	sta palette, x
	inx
	cpx #32
	bcc paletteloop

	; clear 1st name table
	jsr clear_nametable

	 lda #<startScreen
    sta nam_ptr
    lda #>startScreen
    sta nam_ptr+1
    jsr load_new_screen

    lda #STATE_TITLE
    sta game_state

	; get the screen to render
	jsr ppu_update

mainloop:
	; skip reading controls if and change has not been drawn
	lda nmi_ready
	cmp #0
	bne mainloop
	; read the gamepad
	jsr gamepad_poll
	lda game_state
	cmp #STATE_TITLE
	bne not_title
		jsr update_title
		jmp done
not_title:
    cmp #STATE_PAUSED
    bne not_paused
        jsr update_pause
        jmp done
not_paused:
    cmp #STATE_END
    bne not_end
        jsr update_end
        jmp done
not_end:
    cmp #STATE_GAMEOVER
    bne playing
        jsr update_game_over
        jmp done
playing:
	lda gamepad
	and #PAD_SELECT
	beq run_game
		jsr pause_game
		jmp done
run_game:
	jsr update_player
	ldx #0
enemy_loop:
    cpx #MAX_ENEMIES
    beq done

    ; Is this enemy alive?
    lda enemy_active,x
    beq next_enemy

    jsr update_enemy

    jsr enemy_player_coll_check
    jsr enemy_fb_coll_check
next_enemy:
    inx
    jmp enemy_loop
    
done:
    lda #1
    sta nmi_ready
    jmp mainloop
.endproc

.proc update_title
    lda gamepad
    and #PAD_START
    beq not_pressed
        jsr start_game
not_pressed:
    rts
.endproc


.proc pause_game
    ; hide every sprite so they don't draw over the pause screen
    ldx #0
    lda #$FF
hide_sprites:
    sta oam, x
    inx
    inx
    inx
    inx
    bne hide_sprites

    lda #<pauseScreen
    sta nam_ptr
    lda #>pauseScreen
    sta nam_ptr+1
    jsr load_new_screen

    lda #STATE_PAUSED
    sta game_state
    rts
.endproc

.proc update_pause
    lda gamepad
    and #PAD_START
    beq not_start
        jsr resume_game
not_start:
    rts
.endproc

.proc show_end_screen
    ldx #0
    lda #$FF
hide_sprites:
    sta oam, x
    inx
    inx
    inx
    inx
    bne hide_sprites
    lda #<endScreen
    sta nam_ptr
    lda #>endScreen
    sta nam_ptr+1
    jsr load_new_screen
    lda #STATE_END
    sta game_state
    rts
.endproc
.proc update_end
    ldx #0
    lda #$FF
hide_sprites:
    sta oam, x
    inx
    inx
    inx
    inx
    bne hide_sprites
    lda gamepad
    and #PAD_START
    beq not_start
    lda #0
    sta current_level
    jsr start_game
not_start:
    rts
.endproc

.proc show_game_over
    ldx #0
    lda #$FF
hide_sprites:
    sta oam, x
    inx
    inx
    inx
    inx
    bne hide_sprites
    lda #<gameOverScreen
    sta nam_ptr
    lda #>gameOverScreen
    sta nam_ptr+1
    jsr load_new_screen
    lda #STATE_GAMEOVER
    sta game_state
    rts
.endproc
.proc update_game_over
    ldx #0
    lda #$FF
hide_sprites:
    sta oam, x
    inx
    inx
    inx
    inx
    bne hide_sprites
    lda gamepad
    and #PAD_START
    beq not_start
    lda #0
    sta current_level
    jsr start_game
not_start:
    rts
.endproc

.proc resume_game
    ldx current_level
    lda level_table_lo, x
    sta nam_ptr
    lda level_table_hi, x
    sta nam_ptr+1
    jsr load_new_screen
     jsr draw_hearts 
    lda door_open           ; the reload put the closed door art back
    beq door_closed
        jsr draw_open_door
door_closed:
    lda #1
    sta hud_dirty           ; redraw the HUD row over the reloaded tiles
    lda #STATE_PLAYING
    sta game_state
    rts
.endproc

.segment "CODE"
.proc load_new_screen
	jsr ppu_off             ; Turn off screen safely on next VBlank

	lda PPU_STATUS
	lda #$20
	sta PPU_VRAM_ADDRESS2
	lda #$00
	sta PPU_VRAM_ADDRESS2

	ldy #0
	ldx #4                  ; 4 * 256 = 1024 bytes
screen_loop:
	lda (nam_ptr), y
	sta PPU_VRAM_IO
	iny
	bne screen_loop
	inc nam_ptr+1
	dex
	bne screen_loop
	jsr ppu_update          ; Turn screen back on
	rts
.endproc


.proc start_game
    lda #<default_nametable
    sta nam_ptr
    lda #>default_nametable
    sta nam_ptr+1
    jsr load_new_screen     ; turns the screen off, loads Level 1, turns it back on
	jsr init_hud  

    lda #0
    sta door_open
    jsr init_player
	jsr init_enemy_rooms

    lda #STATE_PLAYING
    sta game_state
    rts
.endproc

.proc update_room_hud
    lda current_level
    clc
    adc #1                  ; 0-based index -> 1-based room number
    jsr set_room
    rts
.endproc

; A = points to add (0-99). Caps at 9999.
.proc add_score
    ldx #0
:   cmp #10             ; split A into tens (X) and ones (A)
    bcc :+
    sbc #10
    inx
    bne :-
:   clc
    adc score+3         ; ones
    cmp #10
    bcc :+
    sbc #10             ; carry stays set
:   sta score+3
    txa                 ; carry from ones flows into this adc
    adc score+2         ; tens
    cmp #10
    bcc :+
    sbc #10
:   sta score+2
    lda score+1         ; hundreds
    adc #0
    cmp #10
    bcc :+
    sbc #10
:   sta score+1
    lda score+0         ; thousands
    adc #0
    cmp #10
    bcc :+
    sbc #10
:   sta score+0
    bcc :+              ; carry set here means we passed 9999
        lda #9
        sta score+0
        sta score+1
        sta score+2
        sta score+3
:   lda #1
    sta hud_dirty
    rts
.endproc

; A = room number (0-99)
.proc set_room
    lda current_level
    clc
    adc #1                  ; 0-based index -> 1-based room number
    ldx #0
:   cmp #10                 ; split into tens (X) and ones (A)
    bcc :+
    sbc #10
    inx
    bne :-
:   sta room+1              ; ones
    stx room+0              ; tens
    lda #1
    sta hud_dirty
    rts
.endproc

.proc init_hud
    lda #0
    sta score+0
    sta score+1
    sta score+2
    sta score+3
    jsr set_room        ; A = 0, also sets hud_dirty
    rts
.endproc

;*****************************************************************
; Our default palette table 16 entries for tiles and 16 entries for sprites
;*****************************************************************

.segment "RODATA"
default_palette:
;.incbin "NESDungeone.pal"
.byte $0F,$16,$27,$30,  $0F,$11,$21,$30,  $0F,$19,$29,$30,  $0F,$14,$24,$34 ;temp colors until the actual .pal file is fixed
.byte $0F,$16,$27,$30,  $0F,$11,$21,$30,  $0F,$19,$29,$30,  $0F,$14,$24,$34
startScreen:
.incbin "startScreen.nam"
default_nametable:
.incbin "Level1.nam"
screen2_nametable:
.incbin "Level2.nam"
screen3_nametable:
.incbin "Level3.nam"
screen4_nametable:
.incbin "Level4.nam"
pauseScreen:
.incbin "pauseScreen.nam"
endScreen:
.incbin "endScreen.nam"
gameOverScreen:
.incbin "gameOverScreen.nam"

NUM_LEVELS = 4 

level_table_lo:
	.byte <default_nametable, <screen2_nametable, <screen3_nametable, <screen4_nametable
level_table_hi:
	.byte >default_nametable, >screen2_nametable, >screen3_nametable, >screen4_nametable

door_col:  .byte 22, 14, 19, 6    ; leftmost door column per level (rows 0-1)
spawn_x:   .byte 40, 40, 40, 40
spawn_y:   .byte 200, 200, 200, 200

; 	; now move the bat if left or right pressed
;  	lda gamepad
;  	and #PAD_L
;  	beq NOT_GAMEPAD_LEFT
;  		; gamepad has been pressed left
;  		lda oam + 3 ; get current X
;  		cmp #0
;  		beq NOT_GAMEPAD_LEFT
;  		sec
;  		sbc #1
;  		sta oam + 3 ; change X to the left
;  NOT_GAMEPAD_LEFT:
;  	lda gamepad
;  	and #PAD_R
;  	beq NOT_GAMEPAD_RIGHT
;  		; gamepad has been pressed right
;  		lda oam + 3 ; get current X
;  		cmp #248
;  		beq NOT_GAMEPAD_RIGHT
;  		clc
;  		adc #1
;  		sta oam + 3 ; change X to the left
;  NOT_GAMEPAD_RIGHT:
;  	; now move our ball
;  	lda oam + (1 * 4) + 0 ; get the current Y
; 	clc
; 	adc d_y ; add the Y velocity
;  	sta oam + (1 * 4) + 0 ; write the change
;  	cmp #0 ; have we hit the top border
;  	bne NOT_HITTOP
;  		lda #1 ; reverse direction
;  		sta d_y
;  NOT_HITTOP:
;  	lda oam + (1 * 4) + 0
;  	cmp #210 ; have we hit the bottom border
;  	bne NOT_HITBOTTOM
;  		lda #$FF ; reverse direction (-1)
;  		sta d_y
;  NOT_HITBOTTOM:
;  	lda oam + (1 * 4) + 3 ; get the current x
;  	clc
;  	adc d_x	; add the X velocity
;  	sta oam + (1 * 4) + 3
;  	cmp #0 ; have we hit the left border
;  	bne NOT_HITLEFT
;  		lda #1 ; reverse direction
;  		sta d_x
;  NOT_HITLEFT:
;  	lda oam + (1 * 4) + 3
;  	cmp #248 ; have we hot the right border
;  	bne NOT_HITRIGHT
;  		lda #$FF ; reverse direction (-1)
;  		sta d_x
;  NOT_HITRIGHT: