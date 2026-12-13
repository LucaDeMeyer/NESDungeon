;*****************************************************************
; Player.inc
;*****************************************************************
.ifndef PLAYER_INC
PLAYER_INC = 1

.globalzp player_x, player_y, player_speed, fb_x, fb_y, fb_active
.global   init_player, update_player

; --- door system ---
.globalzp door_open           ; defined in CollisionChecks.s
.global door_col, spawn_x, spawn_y   ; tables in NESDungeone.s
.global open_door, draw_open_door, draw_hearts ; defined in Player.s (Enemy.s will call it later)
.global Check_Door_Tile        ; defined in CollisionChecks.s

DOOR_WIDTH     = 4
DOOR_OPEN_TILE = $00           

.endif
