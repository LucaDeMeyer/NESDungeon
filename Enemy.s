;*****************************************************************
; Enemy Logic
;*****************************************************************
.include "NESLib.inc"
.include "Enemy.inc"
.import Set_Collison_Map
;.import Check_Solid_Tile

MAX_ENEMIES = 4 ; the amount of enemies in the room with the highest amount of enemies, needed to reserve te memory for that room


.segment "ZEROPAGE"

current_enemies:    .res 1 ;this can change each room 
enemy_x:            .res MAX_ENEMIES ;enemy X pos
enemy_y:            .res MAX_ENEMIES ;enemy Y pos
enemy_speed:        .res MAX_ENEMIES ;enemy speed (if enemies can have different speeds) idk yet
enemy_direction_x:  .res MAX_ENEMIES ; X direction of the enemy movement 
enemy_direction_y:  .res MAX_ENEMIES ; Y direction of the enemy movement 

enemy_velocity_x: .res 1
enemy_velocity_y: .res 1
col_ptr:        .res 2 ;current collison map
temp_x:         .res 1
temp_y:         .res 1
col_addr:       .res 2 ;address of the current tile

temppos_x:         .res 1
temppos_y:         .res 1

.segment "RODATA"
.include "RoomCollisionMaps.asm"


.segment "CODE"
.proc init_enemy_room1


    lda #$01
    sta current_enemies

    ; Enemy 0
    lda #100
    sta enemy_x
    sta enemy_y

    lda #$00
    sta enemy_velocity_x

    lda #$01
    sta enemy_velocity_y

    ; jsr Set_Collison_Map

    rts
.endproc

.proc Update_Enemy_Position

    ; Store enemy Y position
    lda enemy_y,x
    sta temppos_y

    ; Store enemy X position
    lda enemy_x,x
    sta temppos_x

    ; Update Y coordinates (4 sprites)
    lda temppos_y
    sta oam+16
    sta oam+20

    clc
    adc #8
    sta oam+24
    sta oam+28

    ; Update X coordinates (4 sprites)
    lda temppos_x
    sta oam+19
    sta oam+27

    clc
    adc #8
    sta oam+23
    sta oam+31

    rts
.endproc


.segment "CODE"
.proc write_enemy1_tiles

    lda #$00
    sta oam+17       ; top-left

    lda #$01
    sta oam+21       ; top-right

    lda #$10
    sta oam+25       ; bottom-left

    lda #$11
    sta oam+29       ; bottom-right

    rts
.endproc

.segment "CODE"
.proc update_enemy

    ; Horizontal collision
    lda enemy_velocity_x,x
    beq check_vertical

    bmi moving_left

    jsr Check_Right_Solid2
    jmp check_vertical

moving_left:
    jsr Check_Left_Solid2

check_vertical:
    ; Vertical collision
    lda enemy_velocity_y,x
    beq move_enemy

    bmi moving_up

    jsr Check_Down_Solid2
    jmp move_enemy

moving_up:
    jsr Check_Up_Solid2

move_enemy:
    ;update logical position
    lda enemy_x,x
    clc
    adc enemy_velocity_x,x 
    sta enemy_x,x

    lda enemy_y,x
    clc
    adc enemy_velocity_y,x
    sta enemy_y,x
    
    ;update sprite position
    jsr Update_Enemy_Position

    jsr write_enemy1_tiles


    rts
.endproc



.segment "CODE"
.proc Check_Solid_Tile2
    ; Calculate (temp_y / 8) * 32 as a 16-bit offset in col_addr
    lda temp_y
    and #$F8            ; Clear the bottom 3 bits round down to a multiple of 8
    sta col_addr
    lda #0
    sta col_addr+1      ; Clear the high byte

    asl col_addr        ; Shift the low byte left by 1 bit old bit 7 moves into the Carry flag
    rol col_addr+1      ; Rotate the high byte left by 1 bit pulling spilled Carry bit into bit 0. Both of these actions multiplied the address by two
    asl col_addr        ; Do this again to multiply by 4
    rol col_addr+1 

    ; Add (temp_x / 8) to col_addr
    lda temp_x
    lsr A               ; Shift right 1 bit divides X by 2
    lsr A               ; Shift right 1 bit divides X by 4
    lsr A               ; Shift right 1 bit divides X by 8
    clc
    adc col_addr        ; Add the tile column (A) to the low byte of col_addr
    sta col_addr
    lda col_addr+1
    adc #0              ; Add 0 + the Carry flag if low byte overflowed past 255 this increments high byte by 1
    sta col_addr+1      ; Save the updated high byte back into col_addr+1

    ;Add base pointer to get final ROM address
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
        sec             ; Set carry flag on walk
        rts
walkable:
    clc                 ; Clear carry flag on no walk
    rts
.endproc


; Checks top-right (X+15, Y) and bottom-right (X+15, Y+15)
.segment "CODE"
.proc Check_Right_Solid2
    lda enemy_x,x ; top-right
    clc
    adc #15
    sta temp_x

    lda enemy_y,x
    sta temp_y
    jsr Check_Solid_Tile2
    bcs @blocked

    lda enemy_y,x ;bottom-right
    clc
    adc #15
    sta temp_y
    jsr Check_Solid_Tile2
@blocked:
    ; Reverse horizontal direction
    lda #$00
    sta enemy_velocity_x,x
    rts
.endproc

; Checks top-left (X, Y) and bottom-left (X, Y+15)
.segment "CODE"
.proc Check_Left_Solid2
    lda enemy_x,x ; top-left
    sta temp_x

    lda enemy_y,x
    sta temp_y
    jsr Check_Solid_Tile2
    bcs @blocked

    lda enemy_y,x ; bottom-left
    clc
    adc #15
    sta temp_y
    jsr Check_Solid_Tile2
@blocked:
    ; Reverse horizontal direction
    lda #$00
    sta enemy_velocity_x,x
    rts
.endproc

; Checks top-left (X, Y) and top-right (X+15, Y)
.segment "CODE"
.proc Check_Up_Solid2
    lda enemy_y,x ; top-left
    sta temp_y

    lda enemy_x,x
    sta temp_x
    lda temp_x
    sta $70
    lda temp_y
    sta $1
    jsr Check_Solid_Tile2
    bcs @blocked

    lda enemy_x,x ; top-right
    clc
    adc #15
    sta temp_x
        lda temp_x
    sta $70
    lda temp_y
    sta $71
    jsr Check_Solid_Tile2
@blocked:
    ; Reverse vert direction
    lda enemy_velocity_y,x
    eor #$FF
    clc
    adc #1
    sta enemy_velocity_y,x
    rts
.endproc

; Checks bottom-left (X, Y+15) and bottom-right (X+15, Y+15)
.segment "CODE"
.proc Check_Down_Solid2
    lda enemy_y,x ; bottom-left
    clc
    adc #15
    sta temp_y

    lda enemy_x,x
    sta temp_x
        lda temp_x
    sta $70
    lda temp_y
    sta $71
    jsr Check_Solid_Tile2
    bcs @blocked

    lda enemy_x,x ; bottom-right
    clc
    adc #15
    sta temp_x
        lda temp_x
    sta $70
    lda temp_y
    sta $71
    jsr Check_Solid_Tile2
@blocked:
        ; Reverse vert direction
    lda enemy_velocity_y,x
    eor #$FF
    clc
    adc #1
    sta enemy_velocity_y,x
    rts
.endproc
