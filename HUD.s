;*****************************************************************
; HUD drawing
;*****************************************************************
.include "NESLib.inc"
.include "Player.inc"

.import player_health

.export add_score, update_room_hud, init_hud

HEART_TILE  = $B0
HEART_EMPTY = $00
HEART_COL   = 0          ; leftmost heart column in row 0
MAX_HEALTH  = 3

.segment "ZEROPAGE"
hud_dirty: .res 1
score:     .res 4       ; [0]=thousands [1]=hundreds [2]=tens [3]=ones, each 0-9
room:      .res 2 		;[0]=tens [1]=ones

.segment "CODE"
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