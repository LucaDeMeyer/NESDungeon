;*****************************************************************
; Enemy Logic
;*****************************************************************
.include "NESLib.inc"
.include "Enemy.inc"
.import Set_Collison_Map
.import Check_Solid_Tile
.importzp enemy_collision_state
.import add_score
.import open_door
.export init_enemy_rooms




.segment "ZEROPAGE"

current_enemies:    .res 1 ;this can change each room, number of enemies of the room
enemy_type:         .res MAX_ENEMIES ;needed for the skull and vampire, vampire is 0 and skull is 1
enemy_active:       .res MAX_ENEMIES ; changes when you kill an enemy 
enemy_x:            .res MAX_ENEMIES ;enemy x pos
enemy_y:            .res MAX_ENEMIES ;enemy y pos
enemy_direction_x:  .res MAX_ENEMIES ; x direction of the enemy movement 
enemy_direction_y:  .res MAX_ENEMIES ; y direction of the enemy movement 

enemy_velocity_x: .res MAX_ENEMIES ;x movement
enemy_velocity_y: .res MAX_ENEMIES ; y movement

temppos_x:         .res MAX_ENEMIES
temppos_y:         .res MAX_ENEMIES
temp_oam_offset:   .res MAX_ENEMIES
temp_random:         .res 1

ENEMY_SCORE = 10 

ANIM_DELAY = 20             ; game frames to show each animation frame (60 per second / 20 = 3 anim fps)

.segment "BSS"

temp_frame_index:  .res 1

anim_frame: .res MAX_ENEMIES          ; current frame within that animation
anim_timer: .res MAX_ENEMIES          ; game frames until the next animation frame

enemy_flip:    .res MAX_ENEMIES ;0 = facing right, $40 = facing left (OAM flip bit)

.segment "RODATA"


; tile ID of each of the  sprites, per animation frame
            ;bouncing enemy                           vampire
frame_tl: .byte $70, $72, $74, $76,     $90, $92, $94, $96, $98, $9A, $9C, $9E
frame_tr: .byte $71, $73, $75, $77,     $91, $93, $95, $97, $99, $9B, $9D, $9F
frame_bl: .byte $80, $82, $84, $86,     $A0, $A2, $A4, $A6, $A8, $AA, $AC, $AE
frame_br: .byte $81, $83, $85, $87,     $A1, $A3, $A5, $A7, $A9, $AB, $AD, $AF

frame_offset:      .byte 4, 0       ; Vampire = 4, skull = 0

.segment "CODE"
.proc init_enemy_rooms ;called at start and every time the room changes

    lda current_level

    cmp #0
    bne check_level_2
    jmp level_1

check_level_2:
    cmp #1
    bne check_level_3
    jmp level_2

check_level_3:
    cmp #2
    bne check_level_4
    jmp level_3

check_level_4:
    cmp #3
    bne invalid_level
    jmp level_4

invalid_level:
    jmp done

level_1:
    lda #$02
    sta current_enemies


    ; Enemy 1
    lda #200
    sta enemy_x

    lda #100
    sta enemy_y

    lda #$01
    sta enemy_velocity_x

    lda #$00
    sta enemy_velocity_y

    lda #0
    sta enemy_type

    lda #0
    sta anim_frame

    lda #ANIM_DELAY
    sta anim_timer

    lda #1
    sta enemy_active 


     ; Enemy 2
    lda #150
    sta enemy_x+1
    sta enemy_y+1

    lda #$00
    sta enemy_velocity_x+1

    lda #$01
    sta enemy_velocity_y+1

    lda #0
    sta enemy_type+1

    lda #0
    sta anim_frame+1

    lda #ANIM_DELAY
    sta anim_timer+1

    lda #1
    sta enemy_active+1 

    jsr Hide_Unused_Enemies
    rts



level_2:

    lda #$03
    sta current_enemies

    ; Enemy 1
    lda #20
    sta enemy_x
    sta enemy_y

    lda #$01
    sta enemy_velocity_x

    lda #$01
    sta enemy_velocity_y

    lda #1
    sta enemy_type

    lda #0
    sta anim_frame

    lda #ANIM_DELAY
    sta anim_timer

    lda #1
    sta enemy_active 


     ; Enemy 2
    lda #170
    sta enemy_x+1

    lda #150
    sta enemy_y+1

    lda #$00
    sta enemy_velocity_x+1

    lda #$01
    sta enemy_velocity_y+1

    lda #0
    sta enemy_type+1

    lda #0
    sta anim_frame+1

    lda #ANIM_DELAY
    sta anim_timer+1

    lda #1
    sta enemy_active+1  

         ; Enemy 3
    lda #140
    sta enemy_x+2

    lda #90
    sta enemy_y+2

    lda #$01
    sta enemy_velocity_x+2

    lda #$00
    sta enemy_velocity_y+2

    lda #0
    sta enemy_type+2

    lda #0
    sta anim_frame+2

    lda #ANIM_DELAY
    sta anim_timer+2

    lda #1
    sta enemy_active+2 

    jsr Hide_Unused_Enemies

    rts

level_3:

    lda #$04
    sta current_enemies

    ; Enemy 1
    lda #140
    sta enemy_x


    lda #60
    sta enemy_y

    lda #$01
    sta enemy_velocity_x

    lda #$00
    sta enemy_velocity_y

    lda #0
    sta enemy_type

    lda #0
    sta anim_frame

    lda #ANIM_DELAY
    sta anim_timer

    lda #1
    sta enemy_active    

     ; Enemy 2
    lda #130
    sta enemy_x+1

    lda #120
    sta enemy_y+1

    lda #$01
    sta enemy_velocity_x+1

    lda #$01
    sta enemy_velocity_y+1

    lda #1
    sta enemy_type+1

    lda #0
    sta anim_frame+1

    lda #ANIM_DELAY
    sta anim_timer+1

    lda #1
    sta enemy_active+1  

         ; Enemy 3
    lda #20
    sta enemy_x+2

    lda #40
    sta enemy_y+2

    lda #$01
    sta enemy_velocity_x+2

    lda #$01
    sta enemy_velocity_y+2

    lda #1
    sta enemy_type+2

    lda #0
    sta anim_frame+2

    lda #ANIM_DELAY
    sta anim_timer+2

    lda #1
    sta enemy_active+2 

             ; Enemy 4
    lda #140
    sta enemy_x+3

    lda #140
    sta enemy_y+3

    lda #$FF
    sta enemy_velocity_x+3

    lda #$FF
    sta enemy_velocity_y+3

    lda #1
    sta enemy_type+3

    lda #0
    sta anim_frame+3

    lda #ANIM_DELAY
    sta anim_timer+3

    lda #1
    sta enemy_active+3 

    jsr Hide_Unused_Enemies

    rts

level_4:
    lda #$04
    sta current_enemies

    ; Enemy 1
    lda #130
    sta enemy_x


    lda #60
    sta enemy_y

    lda #$01
    sta enemy_velocity_x

    lda #$00
    sta enemy_velocity_y

    lda #1
    sta enemy_type

    lda #0
    sta anim_frame

    lda #ANIM_DELAY
    sta anim_timer

    lda #1
    sta enemy_active  

     ; Enemy 2
    lda #170
    sta enemy_x+1

    lda #170
    sta enemy_y+1

    lda #$01
    sta enemy_velocity_x+1

    lda #$01
    sta enemy_velocity_y+1

    lda #1
    sta enemy_type+1

    lda #0
    sta anim_frame+1

    lda #ANIM_DELAY
    sta anim_timer+1

    lda #1
    sta enemy_active+1  

         ; Enemy 3
    lda #30
    sta enemy_x+2

    lda #160
    sta enemy_y+2

    lda #$FF
    sta enemy_velocity_x+2

    lda #$FF
    sta enemy_velocity_y+2

    lda #1
    sta enemy_type+2

    lda #0
    sta anim_frame+2

    lda #ANIM_DELAY
    sta anim_timer+2

    lda #1
    sta enemy_active+2 

             ; Enemy 4
    lda #80
    sta enemy_x+3

    lda #140
    sta enemy_y+3

    lda #$00
    sta enemy_velocity_x+3

    lda #$01
    sta enemy_velocity_y+3

    lda #0
    sta enemy_type+3

    lda #0
    sta anim_frame+3

    lda #ANIM_DELAY
    sta anim_timer+3

    lda #1
    sta enemy_active+3 

    jsr Hide_Unused_Enemies
    rts

done:
    rts
.endproc

.proc kill_enemy
    ; x = enemy index

    lda enemy_active,x
    beq skip_kill           ; already dead/unused -> no points, no decrement

    txa
    pha                     ; add_score clobbers X
    lda #ENEMY_SCORE
    jsr add_score
    pla
    tax

    lda #0
    sta enemy_active,x
    sta enemy_collision_state,x

    jsr hide_enemy_oam      ; hide sprites before open_door calls ppu_update

    dec current_enemies
    txa     ; copy x to a
    pha     ; save x to stack for later since play sfx clobbers x
    lda #SFX_SCORE ;play sfx
    jsr play_sfx
    lda current_enemies
    bne done
    jsr open_door
 
done:
    pla
    tax
    rts

skip_kill:
    lda #0
    sta enemy_active,x
    sta enemy_collision_state,x
hide_enemy_oam:
    ; hide enemy 4 sprites in OAM
    txa
    asl
    asl
    asl
    asl
    clc
    adc #16
    tay

    lda #$F0
    sta oam,y
    sta oam+4,y
    sta oam+8,y
    sta oam+12,y

    rts
.endproc

.proc Hide_Unused_Enemies
    ldx current_enemies

loop:
    cpx #MAX_ENEMIES
    beq done

    lda #0
    sta enemy_active,x      ; ensure unused slots skip score and decrement
    jsr kill_enemy

    inx
    jmp loop

done:
    rts
.endproc

.proc Update_Enemy_Position

    ; calculate OAM offset: 16 + (enemy index * 16) because sprinte is 4 8*8 tiles so 16
    txa
    asl
    asl
    asl
    asl
    clc
    adc #16
    tay  


    ; store enemy y pos
    lda enemy_y,x
    sta temppos_y

    ; store enemy x pos
    lda enemy_x,x
    sta temppos_x

    ; update y coordinates
    lda temppos_y
    sta oam,y
    sta oam+4,y

    clc
    adc #8
    sta oam+8,y
    sta oam+12,y

    ; update x coord
    lda temppos_x
    sta oam+3,y
    sta oam+11,y

    clc
    adc #8
    sta oam+7,y
    sta oam+15,y

    rts
.endproc


.segment "CODE"
.proc write_enemy_tiles

    ; calculate OAM offset
    txa
    asl
    asl
    asl
    asl
    clc
    adc #16
    sta temp_oam_offset

   ; calculate frame table index
    lda enemy_type,x
    tay
    lda frame_offset,y
    clc
    adc anim_frame,x
    sta temp_frame_index

    ; check if enemy facing left
    lda enemy_flip,x
    bne facing_left


facing_right:

 ; topleft
    ldy temp_frame_index
    lda frame_tl,y
    ldy temp_oam_offset
    sta oam+1,y

    ; top right
    ldy temp_frame_index
    lda frame_tr,y
    ldy temp_oam_offset
    sta oam+5,y

    ; bottom left
    ldy temp_frame_index
    lda frame_bl,y
    ldy temp_oam_offset
    sta oam+9,y

    ; bottom  right
    ldy temp_frame_index
    lda frame_br,y
    ldy temp_oam_offset
    sta oam+13,y



    jmp write_flip


facing_left:
  ; top left becomes top right
    ldy temp_frame_index
    lda frame_tr,y
    ldy temp_oam_offset
    sta oam+1,y

    ; top right becomes top left
    ldy temp_frame_index
    lda frame_tl,y
    ldy temp_oam_offset
    sta oam+5,y

  ; bottom left becomes bottom right
    ldy temp_frame_index
    lda frame_br,y
    ldy temp_oam_offset
    sta oam+9,y

    ; top bottom becomes bottom left
    ldy temp_frame_index
    lda frame_bl,y
    ldy temp_oam_offset
    sta oam+13,y

write_flip: ;for when the nemy hits a wall
    ldy temp_oam_offset
    lda enemy_flip,x
    sta oam+2,y
    sta oam+6,y
    sta oam+10,y
    sta oam+14,y

    rts

.endproc

.proc Update_Enemy_Animation

    lda anim_timer,x
    beq next_frame

    dec anim_timer,x ;decrease from 20 
    rts

next_frame:
    lda #ANIM_DELAY
    sta anim_timer,x ;reset it a at 20

    inc anim_frame,x

    lda anim_frame,x
    cmp #4
    bcc done

    lda #0
    sta anim_frame,x

done:
    rts
.endproc

.proc Update_Enemy_Flip
    lda enemy_velocity_x,x
    beq done            ; no horiz movement

    bmi facing_left     ; negative speed = moving left

facing_right:
    lda #$00
    sta enemy_flip,x
    rts

facing_left:
    lda #$40
    sta enemy_flip,x

done:
    rts
.endproc


.segment "CODE"
.proc update_enemy
    lda enemy_velocity_x,x ;x axis first
    beq check_vertical
    
    
    ; apply movement
    clc
    adc enemy_x,x
    sta enemy_x,x
    
    ; check witch direction we go
    lda enemy_velocity_x,x
    bmi moving_left  
    
    ; moving right: check right
    jsr Check_Right_Solid
    bcc check_vertical ;its ok, go to vert check
    
    ; undo if wall is hit
    lda enemy_x,x
    sec
    sbc enemy_velocity_x,x
    sta enemy_x,x
    
    
    ; then reverse direction
    jsr reverse_x
    jmp check_vertical

moving_left:
    ; moving left, check left
    jsr Check_Left_Solid
    bcc check_vertical ;its ok, go to vert check
    
    ; undo if wall is hit
    lda enemy_x,x
    clc
    adc #1 ; because velocity is 1
    sta enemy_x,x
    
    
    ; reverse direction
    jsr reverse_x

check_vertical:
    lda enemy_velocity_y,x
    beq draw_enemy ;if no vert movement go skip
    
    ; apply movement
    clc
    adc enemy_y,x
    sta enemy_y,x
    
    ; check witch direction we go
    lda enemy_velocity_y,x
    bmi moving_up
    
    ; moving down: check bottom
    jsr Check_Down_Solid
    bcc draw_enemy
    
    ; undo if wall is hit
    lda enemy_y,x
    sec
    sbc enemy_velocity_y,x
    sta enemy_y,x
    
    ; reverse direction
    jsr reverse_y
    jmp draw_enemy

moving_up:
    ; moving up: Check top
    jsr Check_Up_Solid
    bcc draw_enemy
    
    ; undo if wall is hit
    lda enemy_y,x
    sec
    sbc enemy_velocity_y,x ; velocity is negative, so subtracting moves it down
    sta enemy_y,x
    
    ; reverse direction
    jsr reverse_y

draw_enemy:
    ; update everything
    jsr Update_Enemy_Flip
    jsr Update_Enemy_Animation
    jsr Update_Enemy_Position
    jsr write_enemy_tiles
    rts

reverse_y:
    lda enemy_velocity_y,x
    eor #$FF
    clc
    adc #1
    sta enemy_velocity_y,x



    lda enemy_type,x     ;  if vampire nothing extra
    beq done

; if skull random x 
    jsr radom_x_dir
    rts

reverse_x:
    lda enemy_velocity_x,x
    eor #$FF
    clc
    adc #1
    sta enemy_velocity_x,x


    lda enemy_type,x     ;  if vampire nothing extra
    beq done

; if skull random x 
    jsr radom_y_dir
    rts
done:
    rts
.endproc


.proc Check_Right_Solid
    ; Top-Right Corner
    lda enemy_x,x
    clc
    adc #15             ; A = X coordinate
    ldy enemy_y,x       ; Y = Y coordinate
    jsr Check_Solid_Tile
    bcs @blocked

    ; Bottom-Right Corner
    lda enemy_x,x
    clc
    adc #15             ; A = X coordinate
    lda enemy_y,x
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda enemy_x,x
    clc
    adc #15             ; Restore A
    jsr Check_Solid_Tile
@blocked:
    rts
.endproc

.proc Check_Left_Solid
    ; Top-Left Corner
    lda enemy_x,x       ; A = X coordinate
    ldy enemy_y,x       ; Y = Y coordinate
    jsr Check_Solid_Tile
    bcs @blocked

    ; Bottom-Left Corner
    lda enemy_y,x
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda enemy_x,x       ; A = X coordinate
    jsr Check_Solid_Tile
@blocked:
    rts
.endproc

.proc Check_Up_Solid
    ; Top-Left Corner
    lda enemy_x,x       ; A = X coordinate
    ldy enemy_y,x       ; Y = Y coordinate
    jsr Check_Solid_Tile
    bcs @blocked

    ; Top-Right Corner
    lda enemy_x,x
    clc
    adc #15             ; A = X coordinate
    ldy enemy_y,x       ; Y = Y coordinate
    jsr Check_Solid_Tile
@blocked:
    rts
.endproc

.proc Check_Down_Solid
    ; Bottom-Left Corner
    lda enemy_y,x
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda enemy_x,x       ; A = X coordinate
    jsr Check_Solid_Tile
    bcs @blocked

    ; Bottom-Right Corner
    lda enemy_y,x
    clc
    adc #15
    tay                 ; Y = Y coordinate
    lda enemy_x,x
    clc
    adc #15             ; A = X coordinate
    jsr Check_Solid_Tile
@blocked:
    rts
.endproc


.proc random_gen ; using Linear Feedback Shift Register
    lda random_seed
    asl 
    bcc no_eor
    eor #$1D ; exculsive or if carry not 0

no_eor:
    sta random_seed
    rts
.endproc


.proc radom_x_dir
    jsr random_gen
    and #$0F ; value between 0 and 15
    sta temp_random

    lda enemy_velocity_x,x
    beq currently_zero

    bmi currently_negative


currently_positive:
    lda temp_random
    cmp #10
    bcc set_positive

    cmp #13
    bcc set_zero

    ; 13-15: reverse direction
    lda #$FF
    sta enemy_velocity_x,x
    rts

currently_negative:
    lda temp_random
    cmp #10
    bcc set_negative

    cmp #13
    bcc set_zero

    ; 13-15: reverse direction
    lda #$01
    sta enemy_velocity_x,x
    rts

currently_zero:
    lda temp_random
    cmp #6
    bcc set_positive

    cmp #9
    bcc set_zero

    ; 9-15: negative direction
    lda #$FF
    sta enemy_velocity_x,x
    rts

set_positive:
    lda #$01
    sta enemy_velocity_x,x
    rts

set_negative:
    lda #$FF
    sta enemy_velocity_x,x
    rts

set_zero:
    lda #$00
    sta enemy_velocity_x,x
    rts
.endproc


.proc radom_y_dir
    jsr random_gen
    and #$0F ; value between 0 and 15
    sta temp_random

    lda enemy_velocity_y,x
    beq currently_zero

    bmi currently_negative


currently_positive:
    lda temp_random
    cmp #10
    bcc set_positive

    cmp #13
    bcc set_zero

    ; 13-15: reverse direction
    lda #$FF
    sta enemy_velocity_y,x
    rts

currently_negative:
    lda temp_random
    cmp #10
    bcc set_negative

    cmp #13
    bcc set_zero

    ; 13-15: reverse direction
    lda #$01
    sta enemy_velocity_y,x
    rts

currently_zero:
    lda temp_random
    cmp #6
    bcc set_positive

    cmp #9
    bcc set_zero

    ; 9-15: negative direction
    lda #$FF
    sta enemy_velocity_y,x
    rts

set_positive:
    lda #$01
    sta enemy_velocity_y,x
    rts

set_negative:
    lda #$FF
    sta enemy_velocity_y,x
    rts

set_zero:
    lda #$00
    sta enemy_velocity_y,x
    rts
.endproc