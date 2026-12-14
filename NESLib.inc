;*****************************************************************
; NESLib.inc - shared header. Include this in EVERY .s file.
; Contains only constants + import/export declarations, so it emits
; no code or data
;*****************************************************************
.ifndef NESLIB_INC
NESLIB_INC = 1

; Define PPU Registers
PPU_CONTROL = $2000 ; PPU Control Register 1 (Write)
PPU_MASK = $2001 ; PPU Control Register 2 (Write)
PPU_STATUS = $2002; PPU Status Register (Read)
PPU_SPRRAM_ADDRESS = $2003 ; PPU SPR-RAM Address Register (Write)
PPU_SPRRAM_IO = $2004 ; PPU SPR-RAM I/O Register (Write)
PPU_VRAM_ADDRESS1 = $2005 ; PPU VRAM Address Register 1 (Write)
PPU_VRAM_ADDRESS2 = $2006 ; PPU VRAM Address Register 2 (Write)
PPU_VRAM_IO = $2007 ; VRAM I/O Register (Read/Write)
SPRITE_DMA = $4014 ; Sprite DMA Register

; Define APU Registers
APU_DM_CONTROL = $4010 ; APU Delta Modulation Control Register (Write)
APU_CLOCK = $4015 ; APU Sound/Vertical Clock Signal Register (Read/Write)

; Joystick/Controller values
JOYPAD1 = $4016 ; Joypad 1 (Read/Write)
JOYPAD2 = $4017 ; Joypad 2 (Read/Write)

; Gamepad bit values
PAD_A      = $01
PAD_B      = $02
PAD_SELECT = $04
PAD_START  = $08
PAD_U      = $10
PAD_D      = $20
PAD_L      = $40
PAD_R      = $80

DIGIT_BASE = $C2   
;audio
SFX_FIREBALL = 0
SFX_SCORE = 1
SFX_LEVEL_SWITCH = 2
SFX_DEATH = 3
SFX_GAME_OVER = 4

;*****************************************************************
; Shared symbols defined in NESLib.s
; (.global = "export it if defined in this file, otherwise import it")
;*****************************************************************
.globalzp nmi_ready, gamepad, gamepad_old          ; zero page variables
.global   oam, palette                ; RAM buffers
.global   ppu_update, ppu_off         ; routines
;nametables
.global   clear_nametable, gamepad_poll
.globalzp nam_ptr, current_level, NUM_LEVELS, hud_dirty, score, room, random_seed
.global level_table_lo, level_table_hi, load_new_screen, show_end_screen, show_game_over
.globalzp x_check, y_check
;audio
.global play_sfx
.global sounds
.global music_data_
.global famistudio_init, famistudio_sfx_init, famistudio_sfx_play, famistudio_update
.global famistudio_music_play, famistudio_music_stop
.endif
