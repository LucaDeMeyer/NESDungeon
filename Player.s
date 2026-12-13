;*****************************************************************
; Player Logic
;*****************************************************************
.include "NESLib.inc"
.include "Player.inc"
.import Set_Collison_Map
.import Check_Solid_Tile
.import update_room_hud
.import Check_Door_Tile
.importzp door_open
.importzp player_hit
.import Check_Damage_Tile

.import init_enemy_rooms


.export open_door
.export draw_hearts

.segment "ZEROPAGE"
player_x:       .res 1 ;player X pos
player_y:       .res 1 ;player Y pos
player_speed:   .res 1 ;player speed
fb_x:           .res 1 ;fireball X pos
fb_y:           .res 1 ;fireball Y pos
fb_active:      .res 1 ;1 = fireball is active, 0 = not active

temp_x:         .res 1
temp_y:         .res 1

ANIM_DELAY = 20             ; game frames to show each animation frame (60 per second / 20 = 3 anim fps)

ANIM_IDLE = 0
ANIM_WALK = 4
ANIM_ATTACK = 8
FB_SPEED = 2                ; pixels fireball moves per frame
FB_ANIM_DELAY = 4           ; game frames between fireball animation frames
FB_TILE = $60               ; starting tile ID for fireball animation
FB_OAM  = 16 + 4 * 16       ; OAM index for fireball sprite

HEART_TILE  = $B0
HEART_EMPTY = $00
HEART_COL   = 0          ; leftmost heart column in row 0
MAX_HEALTH  = 3

player_state:   .res 1  ; 0 = Normal, 1 = Attacking

.segment "BSS"

anim_base:  .res 1          ; start offset of the current animation (ANIM_IDLE / ANIM_WALK)
anim_frame: .res 1          ; current frame within that animation, 0-3
anim_timer: .res 1          ; game frames until the next animation frame

player_flip:    .res 1 ;0 = facing right, $40 = facing left (OAM flip bit)
fb_dx: .res 1    ; horizontal direction: -1 = left, 0 = none, 1 = right
fb_dy: .res 1    ; vertical direction: -1 = up, 0 = none, 1 = down
fb_frame: .res 1 ; current fireball animation frame (0-3)
fb_timer: .res 1 ; timer counting down to next fireball animation frame
fb_step: .res 1  ; alternates X/Y movement for diagonal fireballs
fb_pending: .res 1   ; 1 = waiting for attack animation frame to spawn

player_health:   .res 1  ; Player health

.segment "RODATA"

; tile ID of each of the 4 sprites, per animation frame
            ;Idle                       ;walking            ;attack
frame_tl: .byte $00, $02, $04, $06,   $20, $22, $24, $26,   $40, $42, $44, $46
frame_tr: .byte $01, $03, $05, $07,   $21, $23, $25, $27,   $41, $43, $45, $47
frame_bl: .byte $10, $12, $14, $16,   $30, $32, $34, $36,   $50, $52, $54, $56
frame_br: .byte $11, $13, $15, $17,   $31, $33, $35, $37,   $51, $53, $55, $57

.segment "CODE"
.proc init_player
    lda #100
    sta player_x
    sta player_y
    
    lda #3
    sta player_health

    lda #1       ; Move 1 pixel per frame
    sta player_speed

    lda #$00
    sta oam+1    ; Top-left ID
    
    lda #$01
    sta oam+5    ; Top-right ID 
    
    lda #$10
    sta oam+9    ; Bottom-left ID
    
    lda #$11
    sta oam+13   ; Bottom-right ID
    
    ; Palette 0 for all pieces
    lda #$00     
    sta oam+2
    sta oam+6
    sta oam+10
    sta oam+14

    lda #ANIM_IDLE
    sta anim_base
    lda #0
    sta anim_frame
    sta anim_timer
    lda #0
    sta player_flip

    jsr Set_Collison_Map
    jsr fb_clear
    jsr draw_hearts 
    rts
.endproc

.segment "CODE"
;Move and draw the player 
.proc update_player
    jsr check_input 
    jsr Check_Damage_Tile
    jsr check_door_exit
    jsr update_fireball ; move and draw any active fireball
    jsr Update_sprite

    lda player_hit
    beq no_damage

    lda #0
    sta player_hit

    lda player_health
    beq no_damage ; if health is already 0, don't subtract more
    sec
    sbc #1
    sta player_health
    bne :+
        lda #SFX_GAME_OVER ;play sfx
        jsr play_sfx
        lda #0
        jsr show_game_over
        jmp no_damage
:   lda #SFX_DEATH ;play sfx
    jsr play_sfx
    lda #0
    jsr draw_hearts

no_damage:
    rts
.endproc

.segment "CODE"
.proc check_input
    ;STATE CHECK
    lda player_state
    beq check_controls
    jmp skip_movement      ; If state is NOT 0 (attacking), skip reading inputs
    ; Check Right
    check_controls:
    lda gamepad
    and #PAD_R
    beq not_right
        lda #$00
        sta player_flip
        lda player_x
        clc
        adc player_speed
        sta player_x
        jsr Check_Right_Solid
        bcc not_right ; no wall, keep new position
            lda player_x ; hit wall, undo
            sec
            sbc player_speed
            sta player_x
not_right:

    ; Check Left
    lda gamepad
    and #PAD_L
    beq not_left
        lda #$40
        sta player_flip
        lda player_x
        sec
        sbc player_speed
        sta player_x
        jsr Check_Left_Solid
        bcc not_left
            lda player_x
            clc
            adc player_speed
            sta player_x
not_left:

    ; Check Up
    lda gamepad
    and #PAD_U
    beq not_up
        lda player_y
        sec
        sbc player_speed
        sta player_y
        jsr Check_Up_Solid
        bcc not_up
            lda player_y
            clc
            adc player_speed
            sta player_y

not_up:

    ; Check Down
    lda gamepad
    and #PAD_D
    beq not_down
        lda player_y
        clc
        adc player_speed
        sta player_y
        jsr Check_Down_Solid
        bcc not_down
            lda player_y
            sec
            sbc player_speed
            sta player_y
not_down:

    ; Check A 
    lda gamepad
    and #PAD_A
    beq not_a
    lda gamepad_old
    and #PAD_A
    lda fb_active
    bne not_a               ; Don't start a fireball if one is already flying
        lda #1
        sta player_state    ; enter attacking state
        sta fb_pending      ; queue fireball to spawn on specific anim frame
not_a:

    ;Check select to switch to switch level
    lda gamepad
    and #PAD_SELECT
    beq not_select
    lda gamepad_old
    and #PAD_SELECT
    bne not_select ; If held from last frame, don't trigger again
        jsr fb_clear ; clear fireball before level change
        inc current_level
        lda current_level
        cmp #NUM_LEVELS
        bcc load_level ; If current_level < NUM_LEVELS, keep going
            lda #0
            sta current_level

load_level:
    tax
    lda level_table_lo, x
    sta nam_ptr
    lda level_table_hi, X
    sta nam_ptr+1
    jsr Set_Collison_Map
    jsr load_new_screen
    jsr update_room_hud
not_select:

skip_movement:              ; <--- We jump here if player_state is 1 (Attacking)
    ; Y positions
    lda player_y
    sta oam+0            ; TL
    sta oam+4            ; TR
    clc
    adc #8
    sta oam+8            ; BL
    sta oam+12           ; BR

    ; X positions: left column at x, right column at x+8
    lda player_x
    sta oam+3            ; TL
    sta oam+11           ; BL
    clc
    adc #8
    sta oam+7            ; TR
    sta oam+15           ; BR

    ; Facing left (Swap X positions of left/right tiles)
    lda player_flip
    beq no_flip
        lda oam+7        ; x+8
        ldx oam+3        ; x
        sta oam+3        ; left column now at x+8
        sta oam+11
        stx oam+7        ; right column now at x
        stx oam+15
no_flip:

    ; Attributes: palette 0 + flip bit
    lda player_flip
    sta oam+2
    sta oam+6
    sta oam+10
    sta oam+14

    lda gamepad
    sta gamepad_old

    rts
.endproc

.segment "CODE"
.proc Update_sprite
    ;Are we attacking?
    lda player_state
    beq check_walk                  ; If 0, check walking
        lda #ANIM_ATTACK
        jmp set_anim

check_walk:
    ;Are we walking?
    lda gamepad
    and #(PAD_U|PAD_D|PAD_L|PAD_R)  ; any direction held?
    beq pick_idle
        lda #ANIM_WALK
        jmp set_anim

pick_idle:
    ;Idle
    lda #ANIM_IDLE
set_anim:
    cmp anim_base                   ; is this already the current animation?
    beq advance                     ; yes: keep playing it
    sta anim_base                   ; no: switch to it
    lda #0
    sta anim_frame                  ; restart from its first frame
    sta anim_timer

advance:
    ; step the frame every ANIM_DELAY game frames
    inc anim_timer
    lda anim_timer
    cmp #ANIM_DELAY
    bcc write_tiles                 ; not time yet
    
    lda #0
    sta anim_timer
    
    inc anim_frame
    lda fb_pending                  ; check for firball queued?
    beq check_wrap
    lda anim_frame
    cmp #2                          ; frame of fireball launch
    bne check_wrap
        lda #0
        sta fb_pending              ; clear pending
        jsr Fireball_Attack

check_wrap:
    lda anim_frame
    cmp #4                          ; Did we reach frame 4?
    bcc write_tiles                 ; If not, continue normally
    
    lda #0                          ; Wrap back to frame 0
    sta anim_frame
    
    ; If we just finished an attack, revert state back to normal
    lda player_state
    beq write_tiles                 ; If we were already normal, skip
    lda #0
    sta player_state                ; Reset to normal state!

write_tiles:
    ;animation start + current frame
    lda anim_base
    clc
    adc anim_frame
    tax
    lda frame_tl,x
    sta oam+1                       ; top-left tile ID
    lda frame_tr,x
    sta oam+5                       ; top-right tile ID
    lda frame_bl,x
    sta oam+9                       ; bottom-left tile ID
    lda frame_br,x
    sta oam+13                      ; bottom-right tile ID
    rts
.endproc

.segment "CODE"
.proc Fireball_Attack ; spawn a fireball in the direction the player is facing
    lda #1
    sta player_state ; ensure we stay in attack state
    lda fb_active
    beq :+           ; if already active, skip spawning
    jmp @done
    :
    ; Determine direction from held buttons (or facing if none)
    lda #0
    sta fb_dx
    sta fb_dy
    lda gamepad
    and #PAD_R
    beq @no_right
    lda #1
    sta fb_dx
@no_right:
    lda gamepad
    and #PAD_L
    beq @no_left
    lda #$FF
    sta fb_dx
@no_left:
    lda gamepad
    and #PAD_D
    beq @no_down
    lda #1
    sta fb_dy
@no_down:
    lda gamepad
    and #PAD_U
    beq @no_up
    lda #$FF
    sta fb_dy
@no_up:
    lda fb_dx
    ora fb_dy
    bne @have_dir ; at least one direction pressed
    ; If no direction pressed, use the player's facing direction
    lda player_flip
    bne @face_left
    lda #1
    sta fb_dx ; facing right
    jmp @have_dir
@face_left:
    lda #$FF
    sta fb_dx ; facing left
@have_dir:
    lda fb_active
    bne @done ; safety: still active?
    ; Calculate spawn position based on player position + direction
    lda player_y
    clc
    adc #4 ; spawn 4 pixels below top edge of player
    bcs @done ; overflow = off screen, abort
    sta fb_y
    lda fb_dx
    bmi @spawn_left
    beq @spawn_x_center
    ; Spawn to the right of the player
    lda player_x
    clc
    adc #16
    bcs @done
    sta fb_x
    jmp @spawn_x_done
@spawn_left:
    ; Spawn to the left of the player
    lda player_x
    sec
    sbc #8
    bcc @done ; underflow
    sta fb_x
    jmp @spawn_x_done
    @spawn_x_center:
    lda player_x
    sta fb_x
@spawn_x_done:
    lda fb_dy
    bmi @spawn_up
    beq @spawn
    ; Adjust Y for downward shot
    lda fb_y
    clc
    adc #8
    bcs @done
    sta fb_y
    jmp @spawn
@spawn_up:
    ; Adjust Y for upward shot
    lda fb_y
    sec
    sbc #8
    bcc @done
    sta fb_y
@spawn:
    lda #1
    sta fb_active ; mark fireball as active
    lda #SFX_FIREBALL ;play sfx
    jsr play_sfx
    lda #0
    sta fb_frame ; start at first animation frame
    sta fb_timer
@done:
    rts
.endproc
.proc fb_clear
    lda #0
    sta fb_active
    sta fb_pending
    lda #255 ; hide the fireball sprite
    sta oam+FB_OAM
    rts
.endproc

.proc update_fireball
    lda fb_active
    bne :+
    jmp @hide ; not active -> make sure it's hidden
    :
    ; Advance animation timer
    inc fb_timer
    lda fb_timer
    cmp #FB_ANIM_DELAY
    bcc @move
    lda #0
    sta fb_timer
    inc fb_frame
    lda fb_frame
    and #3 ; wrap to 0-3
    sta fb_frame
@move:
    ; Movement: if both dx and dy set, alternate which axis moves (for diagonal movement)
     lda fb_dx
    beq @move_y
    lda fb_dy
    beq @move_x
    lda fb_step
    eor #1
    sta fb_step
    bne @move_y
@move_x:
    lda fb_dx
    bmi @move_left
    ; move right
    lda fb_x
    clc
    adc #FB_SPEED
    bcs @despawn ; went off right edge
    sta fb_x
    jmp @hit
@move_left:
    lda fb_x
    cmp #FB_SPEED
    bcc @despawn ; went off left edge
    sbc #FB_SPEED
    sta fb_x
    jmp @hit
@move_y:
    lda fb_dy
    beq @hit
    bmi @move_up
    ; move down
    lda fb_y
    clc
    adc #FB_SPEED
    bcs @despawn
    sta fb_y
    jmp @hit
@move_up:
    lda fb_y
    cmp #FB_SPEED
    bcc @despawn
    sbc #FB_SPEED
    sta fb_y
@hit:
    ; Check for collisions with solid tiles
    ldy fb_y
    lda fb_dx
    beq @y_edge
    bmi @hit_left
    ; Check right edge of fireball
    lda fb_x
    clc
    adc #7
    bcs @despawn
    jmp @hit_y
@hit_left:
    lda fb_x
@hit_y:
    jsr Check_Solid_Tile
    bcs @despawn ; hit a solid tile -> despawn
@y_edge:
    lda fb_dy
    beq @draw
    bmi @check_up
    ; Check bottom edge of fireball
    lda fb_y
    clc
    adc #7
    bcs @despawn
    tay
    jmp @check_y
@check_up:
    ldy fb_y
@check_y:
    lda fb_x
    jsr Check_Solid_Tile
    bcs @despawn
@draw:
    ; Write fireball sprite to OAM
    lda fb_y
    sta oam+FB_OAM
    lda fb_frame
    clc
    adc #FB_TILE ; tile ID = base + frame
    sta oam+FB_OAM+1
    lda #$02 ; palette / attributes
    sta oam+FB_OAM+2
    lda fb_x
    sta oam+FB_OAM+3
    rts
@despawn:
    lda #0
    sta fb_active ; deactivate
@hide:
    lda #255
    sta oam+FB_OAM ; hide sprite
    rts
.endproc

; Checks top-right (X+15, Y), middle-right (X+15, Y+7), and bottom-right (X+15, Y+15)
.segment "CODE"
.proc Check_Right_Solid
    ; 1. Check top-right
    lda player_x
    clc
    adc #15             ; A = X coordinate
    ldy player_y        ; Y = Y coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 2. Check middle-right
    lda player_y
    clc
    adc #7
    tay                 ; Y = Y coordinate
    lda player_x
    clc
    adc #15             ; A = X coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 3. Check bottom-right
    lda player_y
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda player_x
    clc
    adc #15             ; A = X coordinate
    jsr Check_Solid_Tile
blocked:
    rts
.endproc

; Checks top-left (X, Y), middle-left (X, Y+7), and bottom-left (X, Y+15)
.segment "CODE"
.proc Check_Left_Solid
    ; 1. Check top-left
    lda player_x        ; A = X coordinate
    ldy player_y        ; Y = Y coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 2. Check middle-left
    lda player_y
    clc
    adc #7
    tay                 ; Y = Y coordinate
    lda player_x        ; A = X coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 3. Check bottom-left
    lda player_y
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda player_x        ; A = X coordinate
    jsr Check_Solid_Tile
blocked:
    rts
.endproc

; Checks top-left (X, Y), top-middle (X+7, Y), and top-right (X+15, Y)
.segment "CODE"
.proc Check_Up_Solid
    ; 1. Check top-left
    lda player_x        ; A = X coordinate
    ldy player_y        ; Y = Y coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 2. Check top-middle
    lda player_x
    clc
    adc #7              ; A = X coordinate
    ldy player_y        ; Y = Y coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 3. Check top-right
    lda player_x
    clc
    adc #15             ; A = X coordinate
    ldy player_y        ; Y = Y coordinate
    jsr Check_Solid_Tile
blocked:
    rts
.endproc

; Checks bottom-left (X, Y+15), bottom-middle (X+7, Y+15), and bottom-right (X+15, Y+15)
.segment "CODE"
.proc Check_Down_Solid
    ; 1. Check bottom-left
    lda player_y
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda player_x        ; A = X coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 2. Check bottom-middle
    lda player_y
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda player_x
    clc
    adc #7              ; A = X coordinate
    jsr Check_Solid_Tile
    bcs blocked

    ; 3. Check bottom-right
    lda player_y
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda player_x
    clc
    adc #15             ; A = X coordinate
    jsr Check_Solid_Tile
blocked:
    rts
.endproc


.proc next_level
    jsr fb_clear                ; remove any live fireball so it doesn't carry over

    inc current_level           ; go to the next level
    lda current_level
    cmp #NUM_LEVELS             ; carry set if current_level >= NUM_LEVELS
    bcc :+                      ; still a valid level -> skip the wrap
        jsr show_end_screen     ; show the end screen
        rts
:   tax                         ; X = level index (A holds the valid index on both paths)

    ; Point nam_ptr at this level's nametable data
    lda level_table_lo, x
    sta nam_ptr
    lda level_table_hi, x
    sta nam_ptr+1

    lda #0
    sta door_open               ; door starts closed on every new level

    ; Put the player at this level's spawn position
    lda spawn_x, x
    sta player_x
    lda spawn_y, x
    sta player_y
    jsr Set_Collison_Map        ; rebuild the collision map for the new level
    jsr load_new_screen         ; draw the new level's screen
    jsr draw_hearts  
    jsr update_room_hud         ; refresh the room/level HUD
    jsr init_enemy_rooms        ; set the enemies for the new room 
    lda #SFX_LEVEL_SWITCH       ;play sfx
    jsr play_sfx
    rts
.endproc

.proc open_door
    lda door_open
    bne done                    ; already open -> nothing to do
    lda #1
    sta door_open               ; set the flag so check_door_exit becomes active
    jsr draw_open_door          ; swap the door tiles on screen
done:
    rts
.endproc

.proc draw_open_door
    jsr ppu_off                 ; disable rendering so VRAM can be written safely
    ldx current_level           ; X = level index, used to look up the door column

    lda PPU_STATUS              ; read to reset the PPU address latch
    lda #$20                    ; high byte of nametable 0 ($2000)
    sta PPU_VRAM_ADDRESS2
    lda door_col, x             ; door's tile column for this level
    clc
    adc #$20                    ; +$20 = one row down (32 tiles per row) -> row 1
    sta PPU_VRAM_ADDRESS2       ; low byte: address is now $2000 + 32 + door column

    ldx #DOOR_WIDTH             ; number of tiles the door spans
    lda #DOOR_OPEN_TILE         ; tile index of the open door
tile:
    sta PPU_VRAM_IO             ; write one tile (the address auto-increments)
    dex
    bne tile                    ; repeat for the full door width

    jsr ppu_update              ; re-enable rendering / apply the update
    rts
.endproc

.proc check_door_exit
    lda door_open
    beq done                    ; door still closed -> can't exit

    ldy player_y                ; Y = player's top edge (enters row 1 once y < 16)
    lda player_x
    clc
    adc #8                      ; A = player_x + 8, the horizontal centre of the sprite
    jsr Check_Door_Tile         ; A = x, Y = y; carry set if that point is a door tile
    bcc done                    ; not on the door -> no exit
    jsr next_level              ; player reached the open door -> next level
done:
    rts
.endproc


.proc draw_hearts
    jsr ppu_off
    lda PPU_STATUS           ; reset address latch
    lda #$20
    sta PPU_VRAM_ADDRESS2
    lda #HEART_COL           ; row 0 -> low byte is just the column
    sta PPU_VRAM_ADDRESS2

    ldx #0                   ; heart index 0..2, left to right
loop:
    lda #HEART_EMPTY
    cpx player_health
    bcs write                ; index >= health -> empty tile
    lda #HEART_TILE
write:
    sta PPU_VRAM_IO
    inx
    cpx #MAX_HEALTH
    bne loop

    jsr ppu_update
    rts
.endproc