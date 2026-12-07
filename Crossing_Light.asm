; Zebra Crossing Light Controller
; 2026 Saran Kumar

        PRESERVE8
        THUMB

        AREA    RESET, DATA, READONLY
        EXPORT  __Vectors
__Vectors
        DCD     0x20001000          
        DCD     Reset_Handler      
        ALIGN

        AREA    |.text|, CODE, READONLY
        ENTRY
        EXPORT  Reset_Handler
        EXPORT  __main

Reset_Handler
__main PROC
    BL Init_System              ; Call the initialization subroutine
    BL Init_Display             ; Initialize the 7-segment display pins

IDLE_STATE
    ; Default state: Green ON, Red/Yellow OFF
    LDR R0, =0x40020014
    LDR R1, [R0]
    BIC R1, R1, #0xE0
    ORR R1, R1, #0x80
    STR R1, [R0]

    ; Buzzer OFF
    LDR R0, =0x40020414
    LDR R1, [R0]
    BIC R1, R1, #0x40
    STR R1, [R0]

POLL_BUTTON
    BL  Flash_Dash_4ms          ; Show "--" while waiting for button

    LDR R2, =0x40020810         ; GPIOC_IDR
    LDR R3, [R2]
    ANDS R3, R3, #0x80          ; Check PC7 button
    BEQ POLL_BUTTON             ; Not pressed button keep showing "--"

    ; Button pressed -- run sequence
    MOV R11, #0                 ; Reset the red-reset flag before sequence starts
    BL Seq_Green_10s
    BL Seq_Green_Blink_5s
    BL Seq_Yellow_5s
    BL Seq_Red_10s_SlowBeep
    BL Seq_Red_5s_FastBeep

    B IDLE_STATE

; =====================================================================
; Hardware Initialization Subroutine
; =====================================================================
Init_System PROC
    ; 1. Enable Clock for GPIOA, GPIOB, GPIOC
    LDR R0, =0x40023830
    LDR R1, [R0]
    ORR R1, R1, #0x07       
    STR R1, [R0]

    ; 2. Configure GPIOA (Red:PA5, Yellow:PA6, Green:PA7) as Traffic light LED Output
    LDR R0, =0x40020000
    LDR R1, [R0]
    BIC R1, R1, #0x0000FC00 
    ORR R1, R1, #0x00005400 
    STR R1, [R0]

    ; 3. Configure GPIOB (PB6) as Buzzer Output
    LDR R0, =0x40020400
    LDR R1, [R0]
    BIC R1, R1, #0x00003000     
    ORR R1, R1, #0x00001000     
    STR R1, [R0]

    ; 4. Configure GPIOC (PC7) as Button input
    LDR R0, =0x40020800
    LDR R1, [R0]
    BIC R1, R1, #0x0000C000 
    STR R1, [R0]

    ; 5. Enable Internal Pull-Down for GPIOC (PC7)
    LDR R0, =0x4002080C
    LDR R1, [R0]
    BIC R1, R1, #0x0000C000 
    ORR R1, R1, #0x00008000 
    STR R1, [R0]
    
    BX LR                       
    ENDP

; =====================================================================
; Display Hardware Initialization Block
; =====================================================================
Init_Display PROC
    PUSH {LR}
    ; Configure PC0-PC6 (segments) and PC8-PC9 (digits) as Outputs
    LDR R0, =0x40020800         ; GPIOC_MODER
    LDR R1, [R0]
    LDR R2, =0x000F0FFF     ; Mask PC0-PC6 and PC8-PC9, skipping PC7
    BIC R1, R1, R2
    LDR R2, =0x00051555     ; PC0-PC6 output + PC8-PC9 output
    ORR R1, R1, R2    
    LDR R2, =0x00051555         ; Set to Output Mode (01)
    ORR R1, R1, R2          
    STR R1, [R0]
    POP {PC}
    ENDP

; =====================================================================
; Seq_Green_10s -- counts down from 15s (first 10s of the green phase)
; =====================================================================
Seq_Green_10s PROC
    PUSH {LR}
    MOV R2, #15            ; Start display at 15
G10_Loop
    BL  Delay_1s            ; Delay_1s multiplexes display using R2
    SUBS R2, R2, #1         ; Decrement display value each second
    CMP R2, #10             ; Stop this subroutine when 10 seconds remain
    BNE G10_Loop           
    POP {PC}
    ENDP

; =====================================================================
; Seq_Green_Blink_5s -- counts down the last 5s of green phase
; =====================================================================
Seq_Green_Blink_5s PROC
    PUSH {LR}
    ; R2 arrives here already = 5 
GB5_Loop
    LDR R0, =0x40020014
    LDR R1, [R0]
    BIC R1, R1, #0x80       ; Green OFF
    STR R1, [R0]
    BL  Delay_500ms         

    LDR R0, =0x40020014
    LDR R1, [R0]
    ORR R1, R1, #0x80       ; Green ON
    STR R1, [R0]
    BL  Delay_500ms         ; Each full blink = 1 second

    SUBS R2, R2, #1         ; Decrement after each full 1s blink cycle
    BNE GB5_Loop
    POP {PC}
    ENDP

; =====================================================================
; Seq_Yellow_5s -- display OFF the entire time
; =====================================================================
Seq_Yellow_5s PROC
    PUSH {LR}
    LDR R0, =0x40020014
    LDR R1, [R0]
    BIC R1, R1, #0xE0
    ORR R1, R1, #0x40           ; Yellow ON
    STR R1, [R0]

    MOV R2, #5                  ; 5 seconds 
Y5_Loop
    MOV R10, #250               ; 250 × 4ms = 1 second
Y5_Inner
    BL  Flash_Dash_4ms          ; Show "--" during yellow
    SUBS R10, R10, #1
    BNE Y5_Inner

    SUBS R2, R2, #1
    BNE Y5_Loop
    POP {PC}
    ENDP
		
; =====================================================================
; Seq_Red_10s_SlowBeep -- counts down from 60-10s 
; =====================================================================
Seq_Red_10s_SlowBeep PROC
    PUSH {LR}
    LDR R0, =0x40020014
    LDR R1, [R0]
    BIC R1, R1, #0xE0
    ORR R1, R1, #0x20           ; Red Solid ON
    STR R1, [R0]

    MOV R2, #60                 ; Display starts at 60

R10_Loop
    ; --- Button reset check (once, first half only) ---
    CMP R11, #1                 ; check if Already used the reset
    BEQ R10_Skip_Check          ; if Yes then skip check entirely

    CMP R2, #30                 ; check if current time more than half of the timer
    BLT R10_Skip_Check          ; if yes then skip

    LDR R0, =0x40020810         ; GPIOC_IDR
    LDR R3, [R0]
    ANDS R3, R3, #0x80          ; Poll PC7
    BEQ R10_Skip_Check          ; if Not pressed then skip

    ; Reset triggered
    MOV R11, #1                 ; Consume the one-time reset
    MOV R2, #60                 ; Restart countdown
    B   R10_Loop                ; Jump back to top (Red LED stays on)

R10_Skip_Check
    BL  Beep_500ms              ; 500ms beep 
    BL  Delay_500ms             ; 500ms silence
    SUBS R2, R2, #1
    CMP R2, #10
    BNE R10_Loop                ; Continue until 10 remaining
    POP {PC}                    ; Hand off R2=10 to fast beep phase
    ENDP
		
		
; =====================================================================
; Seq_Red_5s_FastBeep -- counts down for last 10s
; =====================================================================
Seq_Red_5s_FastBeep PROC
    PUSH {LR}
    ; R2 = 10 on entry from slow beep phase
R5_Outer
    MOV R9, #2              ; 2 fast blinks per displayed second
R5_Inner
    LDR R0, =0x40020014
    LDR R1, [R0]
    ORR R1, R1, #0x20       ; Red ON
    STR R1, [R0]
    BL  Beep_250ms

    LDR R0, =0x40020014
    LDR R1, [R0]
    BIC R1, R1, #0x20       ; Red OFF
    STR R1, [R0]
    BL  Delay_250ms

    SUBS R9, R9, #1
    BNE R5_Inner            ; Inner: 2 cycles of 500ms = 1 full second

    SUBS R2, R2, #1         ; Only decrement display once per second
    BNE R5_Outer
    POP {PC}
    ENDP
; =====================================================================
; Buzzer Tone Generators 
; =====================================================================


; Beep buzzer slowly for 500ms
Beep_500ms PROC
    PUSH {LR}
    MOV R5, #250            ; Loop 250 times (250 * 2ms = 500ms)
    LDR R4, =0x40020414     ; GPIOB_ODR
B500_Loop
    LDR R1, [R4]
    ORR R1, R1, #0x40       ; Buzzer Pin High
    STR R1, [R4]
    BL  Delay_1ms
    
    LDR R1, [R4]
    BIC R1, R1, #0x40       ; Buzzer Pin Low
    STR R1, [R4]
    BL  Delay_1ms
    
    SUBS R5, R5, #1
    BNE B500_Loop
    POP {PC}
    ENDP


; Beep buzzer quickly for 250ms
Beep_250ms PROC
    PUSH {LR}
    MOV R5, #125            ; Loop 125 times (125 * 2ms = 250ms)
    LDR R4, =0x40020414     ; GPIOB_ODR
B250_Loop
    LDR R1, [R4]
    ORR R1, R1, #0x40       ; Buzzer Pin High
    STR R1, [R4]
    BL  Delay_1ms
    
    LDR R1, [R4]
    BIC R1, R1, #0x40       ; Buzzer Pin Low
    STR R1, [R4]
    BL  Delay_1ms
    
    SUBS R5, R5, #1
    BNE B250_Loop
    POP {PC}
    ENDP

; =====================================================================
; 2 Digit Display Multiplexing Code 
; =====================================================================


; Display ‘--’ for for 4ms
Flash_Dash_4ms PROC
    PUSH {R1, R4, R3, LR}
    LDR R4, =0x40020814     ; GPIOC_ODR

    ; Anti-ghosting blank
    MOV R1, #0x0000
    STR R1, [R4]
    MOV R3, #40
FD_Blank1
    SUBS R3, R3, #1
    BNE FD_Blank1

    ; Digit 1 (Tens): PC8=1, PC9=0, segments = dash (0x40)
    MOV R1, #0x0140         ; PC8 | 0x40
    STR R1, [R4]
    BL  Delay_2ms

    ; Anti-ghosting blank between digits
    MOV R1, #0x0000
    STR R1, [R4]
    MOV R3, #40
FD_Blank2
    SUBS R3, R3, #1
    BNE FD_Blank2

    ; Digit 2 (Ones): PC8=0, PC9=1, segments = dash (0x40)
    MOV R1, #0x0240         ; PC9 | 0x40
    STR R1, [R4]
    BL  Delay_2ms

    ; Post-cycle clear
    MOV R1, #0x0000
    STR R1, [R4]

    POP {R1, R4, R3, PC}
    ENDP


; Display Tens Value for 2ms
Flash_Tens_2ms PROC
    PUSH {R0, R1, R4, R5, R6, R7, R8, LR}
    MOV R6, R2              ; Copy timer to R6
    MOV R5, #0              ; R5 = Tens
Div1
    CMP R6, #10
    BLT Div1_Done
    SUB R6, R6, #10
    ADD R5, R5, #1
    B   Div1
Div1_Done
    LDR R7, =Digit_Table
    LSL R8, R5, #2
    LDR R8, [R7, R8]
    
    LDR R4, =0x40020814

    ; Force both digit common lines to 0 (OFF)
    MOV R1, #0x0000         
    STR R1, [R4]
    
    ; stabilization loop
    MOV R3, #40
S_Loop1
    SUBS R3, R3, #1
    BNE S_Loop1

    ; Turn ON Digit 1 (Tens) -> PC8=1, PC9=0
    MOV R1, #0x0100         
    ORR R1, R1, R8
    STR R1, [R4]

    BL  Delay_2ms
    POP {R0, R1, R4, R5, R6, R7, R8, PC}
    ENDP


; Display Ones Value for 2ms
Flash_Ones_2ms PROC
    PUSH {R0, R1, R4, R5, R6, R7, R8, LR}
    MOV R6, R2              ; R6 = Ones
Div2
    CMP R6, #10
    BLT Div2_Done
    SUB R6, R6, #10
    B   Div2
Div2_Done
    LDR R7, =Digit_Table
    LSL R8, R6, #2
    LDR R8, [R7, R8]
    
    LDR R4, =0x40020814

    ; Force both digit common lines to 0 (OFF)
    MOV R1, #0x0000         
    STR R1, [R4]
    
    ; stabilization loop
    MOV R3, #40
S_Loop2
    SUBS R3, R3, #1
    BNE S_Loop2

    ; Turn ON Digit 2 (Ones) -> PC8=0, PC9=1
    MOV R1, #0x0200         
    ORR R1, R1, R8
    STR R1, [R4]

    BL  Delay_2ms
    
    ; Post-cycle clear 
    MOV R1, #0x0000
    STR R1, [R4]

    POP {R0, R1, R4, R5, R6, R7, R8, PC}
    ENDP

; =====================================================================
; Delay Subroutines
; =====================================================================
Delay_1s PROC
    PUSH {R10, LR}
    MOV R10, #250           ; 250 loops * 4ms = 1 second
D1s_Loop
    BL  Flash_Tens_2ms      ; Blink Tens and Ones two times for 4ms 
    BL  Flash_Ones_2ms
    SUBS R10, R10, #1
    BNE D1s_Loop
    POP {R10, PC}
    ENDP

Delay_500ms PROC
    PUSH {R10, LR}
    MOV R10, #125           ; 125 loops * 4ms = 500ms
D500_Loop
    BL  Flash_Tens_2ms      ; Blink Tens and Ones two times for 4ms 
    BL  Flash_Ones_2ms
    SUBS R10, R10, #1
    BNE D500_Loop
    POP {R10, PC}
    ENDP

Delay_250ms PROC
    PUSH {R10, LR}
    MOV R10, #62            ; 62 loops * 4ms = ~250ms
D250_Loop
    BL  Flash_Tens_2ms      ; Blink Tens and Ones two times for 4ms
    BL  Flash_Ones_2ms
    SUBS R10, R10, #1
    BNE D250_Loop
    POP {R10, PC}
    ENDP

Delay_1ms PROC
    LDR R3, =0x00001500     ; Create delay of 1ms
Delay1ms_Loop
    SUBS R3, R3, #1
    BNE Delay1ms_Loop
    BX  LR
    ENDP

Delay_2ms PROC
    LDR R3, =0x00002A00     ; Create delay of 2ms
D2ms_Loop
    SUBS R3, R3, #1
    BNE D2ms_Loop
    BX  LR
    ENDP

Delay_1s_NoDisplay PROC
    LDR R3, =0x000F4240     ; ~1 second busy-wait at clock speed             
D1s_ND_Loop
    SUBS R3, R3, #1
    BNE D1s_ND_Loop
    BX  LR
    ENDP

; =====================================================================
; Look-up Table Array Data Struct
; =====================================================================
    ALIGN
Digit_Table
    DCD 0x3F    ; 0 
    DCD 0x06    ; 1
    DCD 0x5B    ; 2
    DCD 0x4F    ; 3
    DCD 0x66    ; 4
    DCD 0x6D    ; 5
    DCD 0x7D    ; 6
    DCD 0x07    ; 7
    DCD 0x7F    ; 8
    DCD 0x6F    ; 9

        ALIGN
        END
