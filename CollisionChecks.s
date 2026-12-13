;*****************************************************************
; Collsion Logic
;*****************************************************************

.include "NESLib.inc"
.include "Player.inc"
.include "Enemy.inc"
.export Set_Collison_Map
.export Check_Solid_Tile
.exportzp door_open
.export Check_Door_Tile
.exportzp player_hit
.export enemy_player_coll_check
.export enemy_fb_coll_check
.exportzp enemy_collision_state
.export Check_Damage_Tile




TILE_DOOR = 2
TILE_DAMAGE = 3


.segment "ZEROPAGE"
col_ptr:        .res 2 ;current collison map
col_addr:       .res 2 ;address of the current tile
door_open:      .res 1
enemy_collision_state: .res MAX_ENEMIES
player_hit:     .res 1 
damage_tile_collision_state: .res 1

.segment "RODATA"
.include "RoomCollisionMaps.asm"

.segment "CODE"
.proc Set_Collison_Map
    lda current_level
    asl A
    tax
    lda RoomTable, X
    sta col_ptr
    lda RoomTable+1, X
    sta col_ptr+1
    rts
.endproc

.segment "CODE"
.proc Check_Solid_Tile

    pha                 ; Push X coordinate to stack to stop invalidating collisions
    
    ; Calculate (Y / 8) * 32 for 
    tya                 ; Move Y coordinate to A register
    and #$F8            ; Round down to multiple of 8
    sta col_addr
    lda #0
    sta col_addr+1      ; Clear the high byte

    asl col_addr        ;Shift the low byte left by 1 bit old bit 7 moves into the Carry flag
    rol col_addr+1      ; Rotate the high byte left by 1 bit pulling spilled Carry bit into bit 0. Both of these actions multiplied the address by two
    asl col_addr        ; Do this again to multiply by 4
    rol col_addr+1

    ; Add (temp_x / 8) to col_addr
    pla                 ; Pull original X coordinate back from stack
    lsr A               ; Shift right 1 bit divides X by 2
    lsr A               ; Shift right 1 bit divides X by 4
    lsr A               ; Shift right 1 bit divides X by 8
    clc
    adc col_addr        ; Add the tile column (A) to the low byte of col_addr
    sta col_addr
    lda col_addr+1
    adc #0              ; Add 0 + the Carry flag if low byte overflowed past 255 this increments high byte by 1
    sta col_addr+1      ; Save the updated high byte back into col_addr+

    ; Add base pointer to get final ROM address
    lda col_addr
    clc
    adc col_ptr
    sta col_addr
    lda col_addr+1
    adc col_ptr+1       
    sta col_addr+1    

    ; Read the tile byte
      ldy #0
    lda (col_addr), y
    beq walkable
    cmp #TILE_DAMAGE ;allows walking on damage tiles
    beq walkable 
    cmp #TILE_DOOR
    bne solid
    lda door_open           ; door tile: solid only while closed
    bne walkable
solid:
    sec
    rts
walkable:
    clc
    rts
.endproc

; A = X pixel, Y = Y pixel. Carry set if that tile is a door tile.
.proc Check_Door_Tile
    jsr Check_Solid_Tile    ; leaves col_addr pointing at the tile
    ldy #0
    lda (col_addr), y
    cmp #TILE_DOOR
    rts
.endproc

.proc Check_Damage_Tile
    ; get centere player
    lda player_y
    clc
    adc #8 
    tay
    lda player_x
    clc
    adc #8
    ;leave col addr pointing at right tile
    jsr Check_Solid_Tile

    ldy #0
    lda (col_addr), y
    cmp #TILE_DAMAGE
    bne not_on_damage

    lda damage_tile_collision_state
    bne done ;no double damage

    ; First frame touching the damage tile
    lda #1
    sta damage_tile_collision_state
    sta player_hit
    rts

not_on_damage:
    lda #0
    sta damage_tile_collision_state
done:
    rts
.endproc
.proc enemy_player_coll_horiz ;using AABB
    lda player_x
    cmp enemy_x,x
    bcc player_left

    sec
    sbc enemy_x,x
    cmp #16
    bcs no_collision

    sec
    rts

player_left:
    ; if player is to left, opposite difference
    lda enemy_x,x
    sec
    sbc player_x
    cmp #16
    bcs no_collision

    sec
    rts

no_collision:
    clc 
    rts

.endproc

.proc enemy_player_coll_vert ;using AABB

    lda player_y
    cmp enemy_y,x
    bcc player_above

    sec
    sbc enemy_y,x
    cmp #16
    bcs no_collision

    sec
    rts

player_above:
    lda enemy_y,x
    sec
    sbc player_y
    cmp #16
    bcs no_collision

    sec
    rts


no_collision:
    clc
    rts
.endproc

.proc enemy_player_coll_check
    jsr enemy_player_coll_horiz
    bcc no_collision

    jsr enemy_player_coll_vert
    bcc no_collision

    lda enemy_collision_state,x
    bne done ; enemy was already colliding

; first collision
    lda #1
    sta enemy_collision_state,x

    lda #1
    sta player_hit

    jmp done

no_collision:
    lda #0
    sta enemy_collision_state,x

done:
    rts

.endproc


.proc enemy_fb_coll_horiz ; using AABB
    lda fb_x
    cmp enemy_x,x
    bcc player_left

    sec
    sbc enemy_x,x
    cmp #8
    bcs no_collision

    sec
    rts

player_left:
    lda enemy_x,x
    sec
    sbc fb_x
    cmp #8
    bcs no_collision

    sec
    rts

no_collision:
    clc
    rts
.endproc


.proc enemy_fb_coll_vert ; using AABB
    lda fb_y
    cmp enemy_y,x
    bcc player_above

    sec
    sbc enemy_y,x
    cmp #8
    bcs no_collision

    sec
    rts

player_above:
    lda enemy_y,x
    sec
    sbc fb_y
    cmp #8
    bcs no_collision

    sec
    rts

no_collision:
    clc
    rts
.endproc


.proc enemy_fb_coll_check
    lda fb_active
    beq no_collision
    
    jsr enemy_fb_coll_horiz
    bcc no_collision

    jsr enemy_fb_coll_vert
    bcc no_collision

    ; Collision detected
    jsr kill_enemy

    rts

no_collision:
    rts
.endproc

