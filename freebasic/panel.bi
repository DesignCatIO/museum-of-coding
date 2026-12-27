' Vector 86 panel. All dimensions and input locations use the same logical grid.
const panelWidth = 430, panelHeight = 324
dim shared as integer zoom = 2
const as ulong ink = &hFF10182D, steel = &hFF2B3651, rim = &hFF606F8B
const as ulong white = &hFFF2F3E5, mist = &hFFD3DCEC, slate = &hFF465878
const as ulong brass = &hFFFFB65A, gold = &hFFFFD474, red = &hFFEF887C
const as ulong phosphor = &hFF66FFC5, dimmed = &hFF75ACAA
const as ulong glass = &hFF091E27, ghost = &hFF0E2C32

type Keycap
    x as integer
    y as integer
    action as string
end type
const capWidth = 52, capHeight = 33
dim shared caps(1 to 35) as Keycap
dim shared glyphs(32 to 126, 0 to 6) as integer

sub setup()
    restore keyboardData
    for i as integer = 1 to 35
        dim col as integer = (i-1) mod 7
        caps(i).x = 14 + 57*col + iif(col >= 3, 8, 0)
        caps(i).y = 114 + 37*((i-1) \ 7)
        read caps(i).action
    next

    ' Original five-column glyphs. Each two hex digits encode one row.
    restore fontData
    do
        dim as string ch, rows
        read ch
        if ch = "" then exit do
        read rows
        for j as integer = 0 to 6
            glyphs(asc(ch),j) = valint("&H" & mid(rows, 2*j+1, 2))
        next
    loop
end sub

function keyAt(byval x as integer, byval y as integer) as integer
    for i as integer = 1 to 35
        with caps(i)
            if x >= .x and x < .x+capWidth and y >= .y and y < .y+capHeight then return i
        end with
    next
    return 0
end function

sub box(byval x as integer, byval y as integer, byval w as integer, byval h as integer, byval tint as ulong)
    line (x*zoom,y*zoom)-((x+w)*zoom-1,(y+h)*zoom-1),tint,bf
end sub

sub frame(byval x as integer, byval y as integer, byval w as integer, byval h as integer, _
          byval topEdge as ulong, byval bottomEdge as ulong)
    box(x,y,w,1,topEdge)
    box(x,y,1,h,topEdge)
    box(x+w-1,y,1,h,bottomEdge)
    box(x,y+h-1,w,1,bottomEdge)
end sub

sub lettering(byval x as integer, byval y as integer, byref msg as string, _
              byval tint as ulong, byval size as integer = 1)
    for i as integer = 0 to len(msg)-1
        for j as integer = 0 to 6
            dim bits as integer = glyphs(msg[i],j)
            for k as integer = 0 to 4
                if bit(bits,4-k) then box(x+(6*i+k)*size,y+j*size,size,size,tint)
            next
        next
    next
end sub

sub centered(byval cx as integer, byval y as integer, byref msg as string, _
             byval tint as ulong, byval size as integer = 2)
    lettering(cx-((6*len(msg)-1)*size)\2,y,msg,tint,size)
end sub

' Segments are tapered at the junctions, with a narrow gap at each corner.
sub digit(byval x as integer, byval y as integer, byval ch as string)
    dim as integer mask
    select case ch
    case "0" to "9"
        static patterns(0 to 9) as integer = {63,6,91,79,102,109,125,7,127,111}
        mask = patterns(valint(ch))
    case "E"
        mask = 121
    case "-", "+"
        mask = 64
    end select
    for i as integer = 0 to 6
        dim as ulong tint = iif(bit(mask,i), phosphor, ghost)
        select case i
        case 0,3,6
            dim as integer sy = y + iif(i=0,0,iif(i=3,34,17))
            box(x+3,sy,12,4,tint)
            box(x+2,sy+1,14,2,tint)
        case else
            dim as integer sx = x + iif(i <= 2,14,0)
            dim as integer sy = y + iif(i=1 or i=5,3,20)
            box(sx,sy+1,4,13,tint)
            box(sx+1,sy,2,15,tint)
        end select
    next
    if ch = "+" then box(x+7,y+12,4,14,phosphor)
end sub

sub displayValue(byref c as Calculator)
    box(13,32,404,74,ink)
    frame(13,32,404,74,ink,rim)
    box(16,35,398,68,glass)
    box(23,41,25,11,phosphor)
    lettering(27,43,iif(c.radians,"RAD","DEG"),glass)
    if c.shifted then lettering(55,43,"2ND",gold)
    dim as string history = c.trace
    if c.pending <> "" then history = formatted(c.accumulator) & " " & c.pending
    if c.problem <> "" then history = c.pending & "   ERR  " & c.problem & "   CE / RETRY"
    lettering(408-6*len(history),43,history,iif(c.problem = "",dimmed,red))
    box(23,54,384,1,ghost)
    dim as string valueText = readout(c)
    dim as integer x = 387, places
    for i as integer = len(valueText) to 1 step -1
        dim as string ch = mid(valueText,i,1)
        if ch = "." then
            box(x+15,92,4,4,phosphor)
            x -= 5
        else
            digit(x,59,ch)
            x -= 21
            places += 1
        end if
    next
    for i as integer = places+1 to 18
        digit(x,59," ")
        x -= 21
    next
end sub

sub drawKey(byval i as integer, byval focused as boolean, byval hot as boolean, _
            byval down as boolean, byval shifted as boolean)
    dim as integer x = caps(i).x, y = caps(i).y
    dim as string action = caps(i).action, labelText = action
    dim as ulong face = slate, textColor = white, edge = rim
    select case action
    case "0" to "9",".","NEG"
        face = mist: textColor = ink: edge = white
    case "AC","CE"
        face = red: textColor = ink: edge = &hFFFFB6A8
    case "2ND","="
        face = brass: textColor = ink: edge = gold
    case "/","*","-","+","^"
        face = &hFF336A75: edge = &hFF6FAEB5
    case "SIN","COS","TAN"
        if shifted then face = gold: textColor = ink: edge = white
    end select
    if action = "2ND" and shifted then down = true
    box(x,y,capWidth,capHeight,ink)
    if hot then frame(x,y,capWidth,capHeight,white,white)
    if focused then frame(x,y,capWidth,capHeight,phosphor,phosphor)
    dim as integer offset = iif(down,2,0)
    box(x+1,y+1+offset,50,30,face)
    frame(x+1,y+1+offset,50,30,iif(down,ink,edge),iif(down,edge,steel))
    if down then box(x+2,y+4,48,1,ink)
    dim as integer cx = x+26, ly = y+9+offset
    select case action
    case "MODE"
        centered(cx,ly+4,"DEG/RAD",white,1)
    case "SIN","COS","TAN"
        if shifted then
            centered(cx,ly,"A" & action,ink)
            exit sub
        end if
        centered(cx,ly-6,"A" & action,gold,1)
        centered(cx,ly+4,action,textColor)
    case "SQR","EXP","^"
        lettering(cx-10,ly,iif(action="EXP","e","x"),textColor,2)
        lettering(cx+3,ly,iif(action="EXP","x",iif(action="^","y","2")),textColor)
    case else
        select case action
        case "ROOT"
            labelText = "vx"
        case "INV"
            labelText = "1/x"
        case "FACT"
            labelText = "x!"
        case "PI"
            labelText = "p"
        case "NEG"
            labelText = "~"
        case "/"
            labelText = "%"
        end select
        centered(cx,ly,labelText,textColor)
    end select
end sub

sub renderPanel(byref c as Calculator, byval focus as integer, byval hover as integer, byval held as integer)
    screenlock
    box(0,0,panelWidth,panelHeight,steel)
    frame(0,0,panelWidth,panelHeight,rim,ink)
    frame(1,1,panelWidth-2,panelHeight-2,slate,ink)
    for i as integer = 0 to 26
        box(14+i,16-cint(6*sin(i*piValue/13)),2,3,phosphor)
    next
    lettering(49,10,"VECTOR",white,2)
    lettering(129,10,"86",brass,2)
    lettering(211,14,"SCIENTIFIC CALCULATOR",mist)
    for j as integer = 0 to 3
        box(346,11+j*4,70,2,iif(j=0,brass,iif(j=1,red,iif(j=2,phosphor,rim))))
    next
    displayValue(c)
    frame(185,114,2,181,ink,rim)
    for k as integer = 1 to 35
        drawKey(k,focus=k,hover=k,held=k,c.shifted)
    next
    lettering(15,305,"F1",gold)
    lettering(33,305,"2ND",mist)
    lettering(68,305,"F2",gold)
    lettering(86,305,"ANGLE",mist)
    lettering(135,305,"F9",gold)
    lettering(153,305,"SIGN",mist)
    lettering(195,305,"ESC",gold)
    lettering(219,305,"CLEAR",mist)
    lettering(302,305,"FREEBASIC / GFXLIB",dimmed)
    screenunlock
    dim as string caption = "Vector 86  |  " & iif(c.radians,"RAD","DEG") & "  |  " & readout(c)
    if c.pending <> "" then caption &= "  " & c.pending
    if c.shifted then caption &= "  2ND"
    if c.problem <> "" then caption &= "  " & c.problem
    windowtitle caption
end sub

    keyboardData:
    data "2ND","MODE","^",   "AC","CE","DEL","/"
    data "SIN","COS","TAN", "7","8","9","*"
    data "SQR","ROOT","INV","4","5","6","-"
    data "LN","LOG","EXP",  "1","2","3","+"
    data "PI","e","FACT",   "NEG","0",".","="
    fontData:
    data "A","0e11111f111111","B","1e11111e11111e","C","0f10101010100f"
    data "D","1e11111111111e","E","1f10101e10101f","F","1f10101e101010"
    data "G","0f10101711110e","H","1111111f111111","I","0e04040404040e"
    data "J","0702020212120c","K","11121418141211","L","1010101010101f"
    data "M","111b1515111111","N","11191515131111","O","0e11111111110e"
    data "P","1e11111e101010","Q","0e11111115120d","R","1e11111e141211"
    data "S","0f10100e01011e","T","1f040404040404","U","1111111111110e"
    data "V","111111110a0a04","W","1111111515150a","X","11110a040a1111"
    data "Y","11110a04040404","Z","1f01020408101f","e","00000e111f100f"
    data "x","0000110a040a11","y","000011110f010e","p","00001f0a0a0a12"
    data "0","0e11131519110e","1","040c040404040e","2","0e11010204081f"
    data "3","1e01010601011e","4","02060a121f0202","5","1f101e0101110e"
    data "6","0710101e11110e","7","1f010204080808","8","0e11110e11110e"
    data "9","0e11110f01011c","-","0000001f000000","+","0004041f040400"
    data "*","00110a040a1100","/","01010204081010","=","00001f001f0000"
    data ".","00000000000606","^","040a1100000000","!","04040404040004"
    data "(","02040808080402",")","08040202020408",">","00100804081000"

    data "%","0004001f000400","~","0004041f04001f","v","03020202120a06"
    data ""
