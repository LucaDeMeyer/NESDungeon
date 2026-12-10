;*****************************************************************
; Enemy.inc
;*****************************************************************
.ifndef ENEMY_INC
ENEMY_INC = 1

MAX_ENEMIES = 4 ; the amount of enemies in the room with the highest amount of enemies, needed to reserve te memory for that room


.globalzp enemy_x, enemy_y, current_enemies, enemy_active
.global   init_enemy_rooms, update_enemy, kill_enemy

.endif
