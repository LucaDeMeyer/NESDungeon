;*****************************************************************
; Level and door logic
;*****************************************************************
.include "NESLib.inc"
.include "Player.inc"

.import Set_Collison_Map
.import update_room_hud
.import init_enemy_rooms
.import fb_clear

.export check_door_exit

.segment "CODE"

; Load the next level, or the end screen after the last
.proc next_level
    jsr fb_clear                ; remove any live fireball so it doesn't carry over

    inc current_level           ; go to the next level
    lda current_level
    cmp #NUM_LEVELS             ; carry set if current_level >= NUM_LEVELS
    bcc :+                      ; still a valid level -> skip the wrap
        jsr show_end_screen     ; show the end screen
        lda #SFX_LEVEL_SWITCH       ; play sfx
        jsr play_sfx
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
    lda #SFX_LEVEL_SWITCH       ; play sfx
    jsr play_sfx
    rts
.endproc



; Open the door once
.proc open_door
    lda door_open
    bne done                    ; already open -> nothing to do
    lda #1
    sta door_open               ; set the flag so check_door_exit becomes active
    jsr draw_open_door          ; swap the door tiles on screen
done:
    rts
.endproc


; Write the open-door tiles to the nametable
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



; Go to the next level if the player is in the open door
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