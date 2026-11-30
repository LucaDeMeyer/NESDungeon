;*****************************************************************
; Collsion Logic
;*****************************************************************

.include "NESLib.inc"
.include "Player.inc"
.export Set_Collison_Map
.export Check_Solid_Tile

.segment "ZEROPAGE"
col_ptr:        .res 2 ;current collison map
col_addr:       .res 2 ;address of the current tile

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
    ; EXPECTS: 
    ; A = X coordinate to check
    ; Y = Y coordinate to check

    pha                 ; Push X coordinate to stack safely
    
    ; Calculate (Y / 8) * 32
    tya                 ; Move Y coordinate to A
    and #$F8            ; Round down to multiple of 8
    sta col_addr
    lda #0
    sta col_addr+1

    asl col_addr        ; * 2
    rol col_addr+1      
    asl col_addr        ; * 4
    rol col_addr+1 

    ; Add (X / 8) to col_addr
    pla                 ; Pull original X coordinate back from stack
    lsr A               ; / 2
    lsr A               ; / 4
    lsr A               ; / 8
    clc
    adc col_addr        
    sta col_addr
    lda col_addr+1
    adc #0              
    sta col_addr+1      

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
        sec             ; Set carry flag = Solid wall
        rts
walkable:
    clc                 ; Clear carry flag = Walkable
    rts
.endproc
