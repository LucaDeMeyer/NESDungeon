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

enemy_velocity_x: .res 1
enemy_velocity_y: .res 1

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

    ;jsr Set_Collison_Map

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



