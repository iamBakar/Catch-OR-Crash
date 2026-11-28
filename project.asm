[org 0x0100]
jmp start

; settings for motions time and all 
FPS equ 140 
DELAY_COUNT equ 17000 ; delay loop count for one frame
BASKET_ROW equ 20 ; top row of the basket (it covers rows 20 to 22)
STEP equ 2 ; columns the basket moves in one frame
MOVE_F equ 8 ; objects move down once in this many frames
SPAWN_CHANCE equ 4 ; an empty slot starts a new object with chance 1 in this number

; all the variables and texts and objects initialization
; major game data 
score: dw 0
minutes: dw 2
seconds: dw 0

basketCol: dw 38 ; left column of the basket
dir: dw 0 ; key pressed in this frame: 0 = none, 1 = left, 2 = right
frames: dw 0 ; frames counted since the last second
seed: dw 1 ; seed for the random numbers
gameOver: dw 0 ; becomes 1 when the game must end
fallTick: dw 0 ; counts frames until the objects may move again

; falling object slots where slot number * 2 is used as the index
slotRow: dw 0, 0, 0
slotCol: dw 0, 0, 0
slotType: dw 0, 0, 0 ; 0 = empty, 1 = coin, 2 = diamond, 3 = star, 4 = bomb
slotBase: dw 1, 27, 53 ; each slot only uses its own part of the screen so objects never overlap

; now object data
; every object = 9 words (3 rows x 3 columns) thus it follows the requirement 
objCoin:
dw 0x0EDC, 0x0EDC, 0x0EDC
dw 0x0EDB, 0x6E24, 0x0EDB
dw 0x0EDF, 0x0EDF, 0x0EDF

objDiamond:
dw 0x0720, 0x0B1E, 0x0720
dw 0x0BDB, 0x0FDB, 0x0BDB
dw 0x0720, 0x0B1F, 0x0720

objStar:
dw 0x0720, 0x0D1E, 0x0720
dw 0x0D11, 0x0FDB, 0x0D10
dw 0x0720, 0x0D1F, 0x0720

objBomb:
dw 0x0720, 0x0C0F, 0x0720
dw 0x07DB, 0x08DB, 0x08DB
dw 0x08DF, 0x08DF, 0x08DF

objBasket:
dw 0x06B3, 0x0720, 0x06B3
dw 0x06B1, 0x06B1, 0x06B1
dw 0x06C0, 0x06C4, 0x06D9 ; here i used built in special characters with ai help that can fill a block with a color, give weave texture to objects and more

; blank object used to erase an object
objBlank:
dw 0x0720, 0x0720, 0x0720
dw 0x0720, 0x0720, 0x0720
dw 0x0720, 0x0720, 0x0720

; objects in the order of their type number
objTable: dw objCoin, objDiamond, objStar, objBomb

; now text data
sSubtitle: db 'Catch the treasure - or CRASH into a bomb!', 0
sCtrl: db 'Controls:', 0
sLeft: db 'LEFT ARROW  = Move basket left', 0
sRight: db 'RIGHT ARROW = Move basket right', 0
sEnter: db '>> Press ENTER to Start <<', 0
sTime: db 'Time: ', 0
sColon: db ':', 0
sScore: db 'Score: ', 0
sName: db 'CATCH OR CRASH', 0
sLeg1: db 'Coin = 5 pts', 0
sLeg2: db 'Diamond = 10 pts', 0
sLeg3: db 'Star = 15 pts', 0
sLeg4: db 'Bomb = Game Over', 0
sFinal: db 'Final Score: ', 0
sWell: db 'Well played!', 0
sExit: db 'Press any key to exit', 0
sDev: db 'Developers:', 0
sDev1: db 'Muhammad Abu Bakar', 0
sDev2: db 'Muhammad Usman', 0
sThanks: db 'Thanks for playing!', 0

; now big letter data for the titles (5 rows per letter, 3 bits per row, 1 = filled block)
letC: db 0x07, 0x04, 0x04, 0x04, 0x07
letA: db 0x07, 0x05, 0x07, 0x05, 0x05
letT: db 0x07, 0x02, 0x02, 0x02, 0x02
letH: db 0x05, 0x05, 0x07, 0x05, 0x05
letO: db 0x07, 0x05, 0x05, 0x05, 0x07
letR: db 0x06, 0x05, 0x06, 0x05, 0x05
letS: db 0x07, 0x04, 0x07, 0x01, 0x07
letG: db 0x07, 0x04, 0x05, 0x05, 0x07
letM: db 0x05, 0x07, 0x07, 0x05, 0x05
letE: db 0x07, 0x04, 0x07, 0x04, 0x07
letV: db 0x05, 0x05, 0x05, 0x05, 0x02 ; trying to print big letters using their binary code, eg for 7 its 111 so it prints 3 blocks 

; ---------------- CLEAR SCREEN ----------------
; ClrScr(fillword)
; [bp+4] = fill word
ClrScr:
push bp
mov bp, sp
push ax
push cx
push di
push es
mov ax, 0xb800
mov es, ax
xor di, di
mov ax, [bp+4]
mov cx, 2000
cld
rep stosw
pop es
pop di
pop cx
pop ax
pop bp
ret 2

; ---------------- PRINT STR ----------------
; PrintStr(row, col, attr, address)
; [bp+4]=address [bp+6]=attr [bp+8]=col [bp+10]=row
PrintStr:
push bp
mov bp, sp
push ax
push dx
push si
push di
push es
mov ax, 0xb800
mov es, ax
mov ax, [bp+10]
mov dx, 80
mul dx
add ax, [bp+8]
shl ax, 1
mov di, ax
mov si, [bp+4]
mov ah, [bp+6]
cld
ps_next:
lodsb
cmp al, 0
je ps_done
stosw
jmp ps_next
ps_done:
pop es
pop di
pop si
pop dx
pop ax
pop bp
ret 8

; ---------------- PRINT NUMBER  ----------------
; PrintNum(row, col, attr, minDigits, number)
; [bp+4]=number [bp+6]=minDigits [bp+8]=attr [bp+10]=col [bp+12]=row
PrintNum:
push bp
mov bp, sp
push ax
push bx
push cx
push dx
push di
push es
mov ax, 0xb800
mov es, ax
mov ax, [bp+12]
mov dx, 80
mul dx
add ax, [bp+10]
shl ax, 1
mov di, ax
mov ax, [bp+4]
mov bx, 10
xor cx, cx
pn_div:
xor dx, dx
div bx
add dl, 30h
push dx
inc cx
cmp ax, 0
jne pn_div
pn_pad:
cmp cx, [bp+6]
jae pn_print
mov dx, '0'
push dx
inc cx
jmp pn_pad
pn_print:
pop dx
mov dh, [bp+8]
mov [es:di], dx
add di, 2
loop pn_print
pop es
pop di
pop dx
pop cx
pop bx
pop ax
pop bp
ret 10

; ---------------- DRAW HLINE ----------------
; DrawHLine(row, attrChar) 
; [bp+4]=attribute:character, [bp+6]=row
DrawHLine:
push bp
mov bp, sp
push ax
push cx
push dx
push di
push es
mov ax, 0xb800
mov es, ax
mov ax, [bp+6]
mov dx, 160
mul dx
mov di, ax
mov ax, [bp+4]
mov cx, 80
cld
rep stosw
pop es
pop di
pop dx
pop cx
pop ax
pop bp
ret 4

; ---------------- DRAW OBJECT ----------------
; DrawObject(row, col, objectAddress)
; [bp+4]=address [bp+6]=col [bp+8]=row, draws one obj
DrawObject:
push bp
mov bp, sp
push ax
push cx
push dx
push si
push di
push es
mov ax, 0xb800
mov es, ax
mov si, [bp+4]
mov ax, [bp+8]
mov dx, 80
mul dx
add ax, [bp+6]
shl ax, 1
mov di, ax
mov dx, 3 ; as per 3x3 obj, this 3 for rows 
do_row:
mov cx, 3 ; each row 3 columns
do_col:
mov ax, [si]
mov [es:di], ax
add di, 2
add si, 2
loop do_col
add di, 154 
dec dx
jnz do_row
pop es
pop di
pop si
pop dx
pop cx
pop ax
pop bp
ret 6

; ---------------- PRINT TIME ----------------
; PrintTime(minutes, seconds)
; [bp+4]=seconds [bp+6]=minutes
PrintTime:
push bp
mov bp, sp
push word 0
push word 2
push word 0x4F
push word sTime
call PrintStr
push word 0
push word 8
push word 0x4F
push word 2
push word [bp+6]
call PrintNum
push word 0
push word 10
push word 0x4F
push word sColon
call PrintStr
push word 0
push word 11
push word 0x4F
push word 2
push word [bp+4]
call PrintNum
pop bp
ret 4

; ---------------- WAIT ENTER ----------------
; waits for ENTER and keeps changing the seed meanwhile, so every game is different
WaitEnter:
push ax
we_loop:
inc word [seed]
mov ah, 1
int 0x16
jz we_loop
mov ah, 0
int 0x16
cmp al, 13
jne we_loop
pop ax
ret

; ---------------- WAIT ANY KEY ----------------
WaitKey:
push ax
mov ah, 0
int 0x16
pop ax
ret

; ---------------- DRAW BIG LETTER ----------------
; DrawBigLetter(row, col, attr, letterAddress)
; [bp+4]=letter address [bp+6]=attr [bp+8]=col [bp+10]=row, draws one 3x5 letter
DrawBigLetter:
push bp
mov bp, sp
push ax
push bx
push cx
push dx
push si
push di
push es
mov ax, 0xb800
mov es, ax
mov ax, [bp+10]
mov dx, 80
mul dx
add ax, [bp+8]
shl ax, 1
mov di, ax
mov si, [bp+4]
mov bh, [bp+6]
mov dx, 5
bl_row:
mov bl, [si]
mov cx, 3
bl_col:
test bl, 0x04
jz bl_skip
mov al, 0xDB
mov ah, bh
mov [es:di], ax
bl_skip:
shl bl, 1
add di, 2
loop bl_col
inc si
add di, 154
dec dx
jnz bl_row
pop es
pop di
pop si
pop dx
pop cx
pop bx
pop ax
pop bp
ret 8

; ---------------- DRAW BIG TITLE ----------------
; writes title on rows 4 to 8
DrawBigTitle:
push word 4
push word 14
push word 0x0C
push word letC
call DrawBigLetter
push word 4
push word 18
push word 0x0E
push word letA
call DrawBigLetter
push word 4
push word 22
push word 0x0C
push word letT
call DrawBigLetter
push word 4
push word 26
push word 0x0E
push word letC
call DrawBigLetter
push word 4
push word 30
push word 0x0C
push word letH
call DrawBigLetter
push word 4
push word 36
push word 0x0E
push word letO
call DrawBigLetter
push word 4
push word 40
push word 0x0C
push word letR
call DrawBigLetter
push word 4
push word 46
push word 0x0E
push word letC
call DrawBigLetter
push word 4
push word 50
push word 0x0C
push word letR
call DrawBigLetter
push word 4
push word 54
push word 0x0E
push word letA
call DrawBigLetter
push word 4
push word 58
push word 0x0C
push word letS
call DrawBigLetter
push word 4
push word 62
push word 0x0E
push word letH
call DrawBigLetter
ret

; ---------------- DRAW BIG GAME OVER ----------------
; writes end on rows 4 to 8
DrawBigGameOver:
push word 4
push word 23
push word 0x0C
push word letG
call DrawBigLetter
push word 4
push word 27
push word 0x0E
push word letA
call DrawBigLetter
push word 4
push word 31
push word 0x0C
push word letM
call DrawBigLetter
push word 4
push word 35
push word 0x0E
push word letE
call DrawBigLetter
push word 4
push word 41
push word 0x0C
push word letO
call DrawBigLetter
push word 4
push word 45
push word 0x0E
push word letV
call DrawBigLetter
push word 4
push word 49
push word 0x0C
push word letE
call DrawBigLetter
push word 4
push word 53
push word 0x0E
push word letR
call DrawBigLetter
ret

; ---------------- SHOW START SCREEN ----------------
ShowStartScreen:
push word 0x0720
call ClrScr

push word 0
push word 0x0CB2
call DrawHLine
push word 1
push word 0x04B1
call DrawHLine
push word 23
push word 0x04B1
call DrawHLine
push word 24
push word 0x0CB2
call DrawHLine

call DrawBigTitle

push word 10
push word 19
push word 0x0E
push word sSubtitle
call PrintStr

push word 12
push word 14
push word objCoin
call DrawObject
push word 12
push word 25
push word objDiamond
call DrawObject
push word 12
push word 36
push word objStar
call DrawObject
push word 12
push word 47
push word objBomb
call DrawObject
push word 12
push word 58
push word objBasket
call DrawObject

push word 16
push word 8
push word 0x0E
push word sCtrl
call PrintStr
push word 17
push word 8
push word 0x0F
push word sLeft
call PrintStr
push word 18
push word 8
push word 0x0F
push word sRight
call PrintStr
push word 16
push word 46
push word 0x0E
push word sDev
call PrintStr
push word 17
push word 46
push word 0x0C
push word sDev1
call PrintStr
push word 18
push word 46
push word 0x0C
push word sDev2
call PrintStr

push word 21
push word 27
push word 0x0E
push word sEnter
call PrintStr
ret

; ---------------- SHOW GAME SCREEN ----------------
ShowGameScreen:
push word 0x0720
call ClrScr

push word 0
push word 0x4F20
call DrawHLine

push word [minutes]
push word [seconds]
call PrintTime

push word 0
push word 33
push word 0x4F
push word sName
call PrintStr

push word 0
push word 62
push word 0x4F
push word sScore
call PrintStr

push word 0
push word 69
push word 0x4F
push word 1
push word [score]
call PrintNum

push word 1
push word 0x0BCD
call DrawHLine
push word 23
push word 0x08C4
call DrawHLine

push word 24
push word 2
push word 0x0E
push word sLeg1
call PrintStr
push word 24
push word 20
push word 0x0B
push word sLeg2
call PrintStr
push word 24
push word 40
push word 0x0D
push word sLeg3
call PrintStr
push word 24
push word 58
push word 0x0C
push word sLeg4
call PrintStr
ret

; ---------------- END SCREEN ----------------
ShowEndScreen:
push word 0x0720
call ClrScr

push word 0
push word 0x0CB2
call DrawHLine
push word 1
push word 0x04B1
call DrawHLine
push word 23
push word 0x04B1
call DrawHLine
push word 24
push word 0x0CB2
call DrawHLine

call DrawBigGameOver

push word 10
push word 30
push word 0x0E
push word sThanks
call PrintStr

push word 11
push word 20
push word objBomb
call DrawObject
push word 11
push word 57
push word objBomb
call DrawObject

push word 12
push word 30
push word 0x0F
push word sFinal
call PrintStr
push word 12
push word 43
push word 0x0E
push word 1
push word [score]
call PrintNum

push word 14
push word 34
push word 0x0C
push word sWell
call PrintStr

push word 16
push word 34
push word 0x0E
push word sDev
call PrintStr
push word 17
push word 31
push word 0x0C
push word sDev1
call PrintStr
push word 18
push word 33
push word 0x0C
push word sDev2
call PrintStr

push word 21
push word 29
push word 0x0E
push word sExit
call PrintStr
ret

; ---------------- RANDOM ----------------
; used pseudo random 
Random:
push cx
push dx
mov ax, [seed]
mov cx, 25173
mul cx
add ax, 13849
mov [seed], ax
mov al, ah
mov ah, 0
mov dx, 0
div bx
mov ax, dx ; using high byte as low byte is less random, ax returns 
pop dx
pop cx
ret

; ---------------- DELAY ----------------
Delay:
push cx
mov cx, DELAY_COUNT
dl_loop:
loop dl_loop
pop cx
ret

; ---------------- PAUSE ----------------
; waits about one second, also im using Pause_ cuz Pause was causing some error 
Pause_:
push cx
mov cx, FPS
pa_loop:
call Delay
loop pa_loop
pop cx
ret

; ---------------- FLUSH KEYS ----------------
FlushKeys:
push ax
fk_next:
mov ah, 1
int 0x16
jz fk_done
mov ah, 0
int 0x16
jmp fk_next
fk_done:
pop ax
ret

; ---------------- READ KEYS ----------------
; dir = the last arrow key found
ReadKeys:
push ax
mov word [dir], 0
rk_next:
mov ah, 1
int 0x16
jz rk_done
mov ah, 0
int 0x16
cmp ah, 0x4B
jne rk_right
mov word [dir], 1
jmp rk_next
rk_right:
cmp ah, 0x4D
jne rk_next
mov word [dir], 2
jmp rk_next
rk_done:
pop ax
ret

; ---------------- MOVE BASKET ----------------
MoveBasket:
push ax
mov ax, [basketCol]
cmp word [dir], 1
je mb_left
cmp word [dir], 2
je mb_right
jmp mb_done
mb_left:
cmp ax, STEP
jb mb_zero
sub ax, STEP
jmp mb_store
mb_zero:
mov ax, 0
jmp mb_store
mb_right:
add ax, STEP
cmp ax, 77
jbe mb_store
mov ax, 77
mb_store:
cmp ax, [basketCol]
je mb_done
push ax
push word BASKET_ROW
push word [basketCol]
push word objBlank
call DrawObject
pop ax
mov [basketCol], ax
mb_done:
pop ax
ret

; ---------------- DRAW BASKET ----------------
DrawBasket:
push word BASKET_ROW
push word [basketCol]
push word objBasket
call DrawObject
ret

; ---------------- DRAW SLOT ----------------
DrawSlot:
push ax
push bx
mov bx, [slotType+si]
dec bx
add bx, bx
mov ax, [objTable+bx]
push word [slotRow+si]
push word [slotCol+si]
push ax
call DrawObject
pop bx
pop ax
ret

; ---------------- ERASE SLOT ----------------
EraseSlot:
push word [slotRow+si]
push word [slotCol+si]
push word objBlank
call DrawObject
ret

; ---------------- ADD SCORE ----------------
AddScore:
push ax
push bx
mov ax, [slotType+si]
mov bx, ax
add ax, ax
add ax, ax
add ax, bx
add [score], ax
push word 0
push word 69
push word 0x4F
push word 1
push word [score]
call PrintNum
pop bx
pop ax
ret

; ---------------- TRY SPAWN ----------------
; slot si is empty, sometimes it gets a new object at the top
TrySpawn:
push ax
push bx
mov bx, SPAWN_CHANCE
call Random
cmp ax, 0
jne ts_done
mov bx, 24
call Random
add ax, [slotBase+si]
mov [slotCol+si], ax
mov word [slotRow+si], 2
mov bx, 20
call Random
mov bx, 1
cmp ax, 8
jb ts_set
mov bx, 2
cmp ax, 13
jb ts_set
mov bx, 3
cmp ax, 16
jb ts_set
mov bx, 4
ts_set:
mov [slotType+si], bx
call DrawSlot
ts_done:
pop bx
pop ax
ret

; ---------------- MOVE SLOT ----------------
; moves the object of slot si one row down and checks if the basket caught it
MoveSlot:
push ax
call EraseSlot
inc word [slotRow+si]
cmp word [slotRow+si], 21
jb ms_check
mov word [slotType+si], 0
jmp ms_done
ms_check:
cmp word [slotRow+si], 18
jb ms_draw
mov ax, [basketCol]
add ax, 2
cmp [slotCol+si], ax
ja ms_draw
mov ax, [slotCol+si]
add ax, 2
cmp ax, [basketCol]
jb ms_draw
cmp word [slotType+si], 4
jne ms_score
mov word [gameOver], 1
jmp ms_clear
ms_score:
call AddScore
ms_clear:
mov word [slotType+si], 0
jmp ms_done
ms_draw:
call DrawSlot
ms_done:
pop ax
ret

; ---------------- UPDATE SLOTS ----------------
; goes through the three slots, empty ones may start a new object, the others fall
UpdateSlots:
push si
inc word [fallTick]
cmp word [fallTick], MOVE_F
jb us_done
mov word [fallTick], 0
mov si, 0
us_next:
cmp si, 6
jae us_done
cmp word [slotType+si], 0
jne us_active
call TrySpawn
jmp us_cont
us_active:
call MoveSlot
us_cont:
cmp word [gameOver], 1
je us_done
add si, 2
jmp us_next
us_done:
pop si
ret

; ---------------- TICK ----------------
Tick:
cmp word [seconds], 0
jne tk_sec
dec word [minutes]
mov word [seconds], 59
jmp tk_show
tk_sec:
dec word [seconds]
tk_show:
push word [minutes]
push word [seconds]
call PrintTime
cmp word [seconds], 0
jne tk_end
cmp word [minutes], 0
jne tk_end
mov word [gameOver], 1
tk_end:
ret

; ---------------- REFRESH GAME ----------------
RefGame:
mov word [score], 0
mov word [minutes], 2
mov word [seconds], 0
mov word [frames], 0
mov word [dir], 0
mov word [basketCol], 38
mov word [gameOver], 0
mov word [fallTick], 0
mov word [slotType], 0
mov word [slotType+2], 0
mov word [slotType+4], 0
ret

; ---------------- PLAY GAME ----------------
PlayGame:
call DrawBasket
pg_loop:
call ReadKeys
call MoveBasket
call UpdateSlots
call DrawBasket
inc word [frames]
cmp word [frames], FPS
jb pg_wait
mov word [frames], 0
call Tick
pg_wait:
call Delay
cmp word [gameOver], 1
jne pg_loop
ret

start:
call ShowStartScreen
call WaitEnter
call RefGame
call ShowGameScreen
call PlayGame
call ShowEndScreen
call Pause_
call FlushKeys
call WaitKey

mov ax, 4C00h
int 21h