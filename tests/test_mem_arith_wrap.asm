// @EXPECT acc 44
// @EXPECT ram 2 15
// @EXPECT ram 3 25
// @EXPECT ram 4 150
// @EXPECT ram 5 255
// @EXPECT ram 6 44
//comment-without-space
LOAD  15//inline-no-space
STORE 2
LOAD  10
ADDM  2
STORE 3
SUBM  2
MULM  2
STORE 4
LOAD  0
SUB   1
STORE 5
ADD   1
JZ    DONE
LOAD  31
STORE 5
DONE:
LOADM 4
MUL   2
STORE 6
HALT
