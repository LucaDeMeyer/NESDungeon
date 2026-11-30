;*****************************************************************
; Enemy Logic
;*****************************************************************
.include "NESLib.inc"
.include "Enemy.inc"
.import Set_Collison_Map
.import Check_Solid_Tile

MAX_ENEMIES = 4 ; the amount of enemies in the room with the highest amount of enemies, needed to reserve te memory for that room


.segment "ZEROPAGE"

current_enemies:    .res 1 ;this can change each room 
enemy_x:            .res MAX_ENEMIES ;enemy X pos
enemy_y:            .res MAX_ENEMIES ;enemy Y pos
enemy_speed:        .res MAX_ENEMIES ;enemy speed (if enemies can have different speeds) idk yet
enemy_direction_x:  .res MAX_ENEMIES ; X direction of the enemy movement 
enemy_direction_y:  .res MAX_ENEMIES ; Y direction of the enemy movement 



.segment "RODATA"
.include "RoomCollisionMaps.asm"


.segment "CODE"
.proc init_enemy_room1

    jsr Set_Collison_Map

    lda #$01
    sta current_enemies

    ; Enemy 0
    lda #150
    sta enemy_x
    sta enemy_y

    lda #$01
    sta enemy_velocity_x

    lda #$00
    sta enemy_velocity_y

   
    rts
.endproc

.proc Update_Enemy_Position

    ; Store enemy Y position
    lda enemy_y,x
    sta temp_y

    ; Store enemy X position
    lda enemy_x,x
    sta temp_x

    ; Update Y coordinates (4 sprites)
    lda temp_y
    sta oam+16
    sta oam+20

    clc
    adc #8
    sta oam+24
    sta oam+28

    ; Update X coordinates (4 sprites)
    lda temp_x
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

    jsr Check_Right_Solid
    jmp check_vertical

moving_left:
    jsr Check_Left_Solid

check_vertical:
    ; Vertical collision
    lda enemy_velocity_y,x
    beq move_enemy

    bmi moving_up

    jsr Check_Down_Solid
    jmp move_enemy

moving_up:
    jsr Check_Up_Solid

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

; Checks top-right (X+15, Y) and bottom-right (X+15, Y+15)
.segment "CODE"
.proc Check_Right_Solid
    lda enemy_x,x ; top-right
    clc
    adc #15
    sta temp_x

    lda enemy_y,x
    sta temp_y
    jsr Check_Solid_Tile
    bcs @blocked

    lda enemy_y,x ;bottom-right
    clc
    adc #15
    sta temp_y
    jsr Check_Solid_Tile
@blocked:
    ; Reverse horizontal direction
    lda #$00
    sta enemy_velocity_x,x
    rts
.endproc

; Checks top-left (X, Y) and bottom-left (X, Y+15)
.segment "CODE"
.proc Check_Left_Solid
    lda enemy_x,x ; top-left
    sta temp_x

    lda enemy_y,x
    sta temp_y
    jsr Check_Solid_Tile
    bcs @blocked

    lda enemy_y,x ; bottom-left
    clc
    adc #15
    sta temp_y
    jsr Check_Solid_Tile
@blocked:
    ; Reverse horizontal direction
    lda #$00
    sta enemy_velocity_x,x
    rts
.endproc

; Checks top-left (X, Y) and top-right (X+15, Y)
.segment "CODE"
.proc Check_Up_Solid
    lda enemy_y,x ; top-left
    sta temp_y

    lda enemy_x,x
    sta temp_x
    jsr Check_Solid_Tile
    bcs @blocked

    lda enemy_x,x ; top-right
    clc
    adc #15
    sta temp_x
    jsr Check_Solid_Tile
@blocked:
    ; Reverse vert direction
    lda #$00
    sta enemy_velocity_x,x

    rts
.endproc

; Checks bottom-left (X, Y+15) and bottom-right (X+15, Y+15)
.segment "CODE"
.proc Check_Down_Solid
    lda enemy_y,x ; bottom-left
    clc
    adc #15
    sta temp_y

    lda enemy_x,x
    sta temp_x
    jsr Check_Solid_Tile
    bcs @blocked

    lda enemy_x,x ; bottom-right
    clc
    adc #15
    sta temp_x
    jsr Check_Solid_Tile
@blocked:
    ; Reverse vert direction
    lda #$00
    sta enemy_velocity_x,x
    rts
.endproc
