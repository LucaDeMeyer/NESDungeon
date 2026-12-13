;*****************************************************************
; Fireball logic
;*****************************************************************
.include "NESLib.inc"
.include "Player.inc"

.import Check_Solid_Tile
.importzp player_state
.import player_flip

.exportzp fb_active
.export fb_pending, fb_clear, update_fireball, Fireball_Attack

FB_SPEED = 2                ; pixels fireball moves per frame
FB_ANIM_DELAY = 4           ; game frames between fireball animation frames
FB_TILE = $60               ; starting tile ID for fireball animation
FB_OAM  = 16 + 4 * 16       ; OAM index for fireball sprite

.segment "ZEROPAGE"
fb_x:           .res 1 ;fireball X pos
fb_y:           .res 1 ;fireball Y pos
fb_active:      .res 1 ;1 = fireball is active, 0 = not active

.segment "BSS"
fb_dx: .res 1    ; horizontal direction: -1 = left, 0 = none, 1 = right
fb_dy: .res 1    ; vertical direction: -1 = up, 0 = none, 1 = down
fb_frame: .res 1 ; current fireball animation frame (0-3)
fb_timer: .res 1 ; timer counting down to next fireball animation frame
fb_step: .res 1  ; alternates X/Y movement for diagonal fireballs
fb_pending: .res 1   ; 1 = waiting for attack animation frame to spawn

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
    sta fb_x
    sta fb_y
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
    jsr fb_clear
    rts
@hide:
    lda #255
    sta oam+FB_OAM ; hide sprite
    rts
.endproc