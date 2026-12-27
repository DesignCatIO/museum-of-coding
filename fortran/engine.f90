module engine
    use iso_fortran_env, only: dp => real64
    use ieee_arithmetic, only: ieee_is_finite
    implicit none
    private
    public :: calculate, dp, limit, pi
    integer, parameter :: limit = 256, depth_limit = 48
    real(dp), parameter :: pi = acos(-1.0_dp)
    character(*), parameter :: digits = '0123456789', letters = 'abcdefghijklmnopqrstuvwxyz'
contains
    subroutine calculate(raw, degrees, ans, value, error)
        character(*), intent(in) :: raw
        logical, intent(in) :: degrees
        real(dp), intent(in) :: ans
        real(dp), intent(out) :: value
        character(*), intent(out) :: error
        character(limit+1) :: text
        integer :: pos, n, i

        value = 0
        error = ''
        if (len(raw) > limit) then
            error = 'Input exceeds 256 bytes'
            return
        end if
        text = raw
        n = len_trim(text)
        do i = 1, n
            if (text(i:i) >= 'A' .and. text(i:i) <= 'Z') text(i:i) = achar(iachar(text(i:i))+32)
        end do
        pos = 1
        value = expression(1, 1)
        call spaces()
        if (pos <= n .and. error == '') error = 'Unexpected input after operand'
        if (value == 0) value = 0.0_dp
    contains
        subroutine spaces()
            do while (pos <= n)
                if (text(pos:pos) /= ' ' .and. text(pos:pos) /= achar(9)) exit
                pos = pos+1
            end do
        end subroutine

        ! Postfix factorial > power > prefix signs > product > sum.
        recursive function expression(minimum, depth) result(x)
            integer, intent(in) :: minimum, depth
            real(dp) :: x, rhs
            integer :: priority
            character :: op

            x = 0
            if (depth > depth_limit) then
                error = 'Nesting exceeds 48 levels'
                return
            end if
            call spaces()
            op = text(pos:pos)
            if (op == '+' .or. op == '-') then
                pos = pos+1
                x = expression(3, depth+1)
                if (op == '-') x = -x
            else
                x = primary(depth)
            end if

            do while (error == '')
                call spaces()
                op = text(pos:pos)
                select case (op)
                case ('!')
                    pos = pos+1
                    x = apply('fact', x)
                    cycle
                case ('^')
                    priority = 4
                case ('*','/')
                    priority = 2
                case ('+','-')
                    priority = 1
                case default
                    return
                end select
                if (priority < minimum) return
                pos = pos+1
                ! Only power admits another operator of the same rank on the right.
                rhs = expression(merge(priority, priority+1, op == '^'), depth+1)
                if (error /= '') return
                x = combine(op, x, rhs)
            end do
        end function

        recursive function primary(depth) result(x)
            integer, intent(in) :: depth
            integer :: start
            real(dp) :: x
            character(:), allocatable :: name

            x = 0
            start = pos
            if (index(digits//'.', text(pos:pos)) > 0) then
                x = number()
                return
            end if
            if (index(letters, text(pos:pos)) > 0) then
                do while (index(letters//digits, text(pos:pos)) > 0)
                    pos = pos+1
                end do
            end if
            name = text(start:pos-1)
            select case (name)
            case ('pi')
                x = pi
                return
            case ('e')
                x = exp(1.0_dp)
                return
            case ('ans')
                x = ans
                return
            end select
            call spaces()
            if (text(pos:pos) /= '(') then
                error = 'Expected a number, constant or function'
                return
            end if
            pos = pos+1
            x = expression(1, depth+1)
            if (error /= '') return
            if (text(pos:pos) /= ')') then
                error = 'Missing closing parenthesis'
                return
            end if
            pos = pos+1
            if (len(name) /= 0) x = apply(name, x)
        end function

        ! Validate the entire numeric token before allowing internal formatted input.
        function number() result(x)
            real(dp) :: x
            integer :: start, count, exponent_start, status
            logical :: nonzero

            x = 0
            start = pos
            do while (index(digits, text(pos:pos)) > 0)
                pos = pos+1
            end do
            count = pos-start
            if (text(pos:pos) == '.') then
                pos = pos+1
                do while (index(digits, text(pos:pos)) > 0)
                    pos = pos+1
                    count = count+1
                end do
            end if
            if (count == 0) then
                error = 'Decimal needs a digit'
                return
            end if
            nonzero = scan(text(start:pos-1),'123456789') > 0
            if (index('ed', text(pos:pos)) > 0) then
                pos = pos+1
                if (index('+-', text(pos:pos)) > 0) pos = pos+1
                exponent_start = pos
                do while (index(digits, text(pos:pos)) > 0)
                    pos = pos+1
                end do
                if (pos == exponent_start) then
                    error = 'Exponent needs a digit'
                    return
                end if
            end if
            read(text(start:pos-1),*,iostat=status) x
            if (status /= 0) then
                error = 'Invalid number'
                x = 0
            else if (.not. ieee_is_finite(x)) then
                error = 'Number too large'
            else if (x == 0 .and. nonzero) then
                error = 'Number too small'
            end if
        end function

        function combine(op, a, b) result(x)
            character, intent(in) :: op
            real(dp), intent(in) :: a, b
            real(dp) :: x
            x = 0
            select case (op)
            case ('+')
                x = a+b
            case ('-')
                x = a-b
            case ('*')
                x = a*b
                if (x == 0 .and. a /= 0 .and. b /= 0) error = 'Product too small'
            case ('/')
                if (b == 0) then
                    error = 'Division by zero'
                else
                    x = a/b
                    if (x == 0 .and. a /= 0) error = 'Quotient too small'
                end if
            case ('^')
                if (a == 0 .and. b <= 0) then
                    error = 'Zero needs a positive exponent'
                else if (a < 0 .and. b /= aint(b)) then
                    error = 'Negative base needs an integer power'
                else
                    x = a**b
                    if (x == 0 .and. a /= 0) error = 'Power too small'
                end if
            end select
            if (.not. ieee_is_finite(x)) error = 'Arithmetic overflow'
        end function

        function apply(name, a) result(x)
            character(*), intent(in) :: name
            real(dp), intent(in) :: a
            real(dp) :: x, angle, quarter
            integer :: j
            x = 0
            select case (name)
            case ('fact')
                if (a < 0 .or. a /= aint(a)) then
                    error = 'Factorial needs a nonnegative integer'
                else if (a > 170) then
                    error = 'Factorial exceeds 170!'
                else
                    x = 1
                    do j = 2, int(a)
                        x = x*j
                    end do
                end if
            case ('sqrt')
                if (a < 0) error = 'Square root needs a nonnegative value'
                if (error == '') x = sqrt(a)
            case ('sq')
                x = combine('*', a, a)
            case ('inv')
                x = combine('/', 1.0_dp, a)
            case ('ln','log10','log')
                if (a <= 0) then
                    error = 'Logarithm needs a positive value'
                else if (name == 'ln') then
                    x = log(a)
                else
                    x = log10(a)
                end if
            case ('exp')
                x = exp(a)
                if (x == 0) error = 'Exponential too small'
            case ('sin','cos','tan')
                quarter = merge(90.0_dp, pi/2, degrees)
                if (abs(a) > 1.0e10_dp*quarter) then
                    error = 'Angle too large for reliable reduction'
                    return
                end if
                angle = a
                if (degrees) angle = mod(a, 360.0_dp)*(pi/180)
                select case (name)
                case ('sin')
                    x = sin(angle)
                case ('cos')
                    x = cos(angle)
                case ('tan')
                    if (abs(abs(mod(a,2*quarter))-quarter) <= 2*spacing(max(abs(a),quarter))) then
                        error = 'Tangent undefined at a quarter-turn'
                    else
                        x = tan(angle)
                    end if
                end select
            case ('asin','acos','atan')
                if (name /= 'atan' .and. abs(a) > 1) then
                    error = 'Inverse sine or cosine needs -1 to 1'
                    return
                end if
                if (name == 'asin') x = asin(a)
                if (name == 'acos') x = acos(a)
                if (name == 'atan') x = atan(a)
                if (degrees) x = x*(180/pi)
            case default
                error = 'Unknown function'
            end select
            if (.not. ieee_is_finite(x)) error = 'Function overflow'
        end function
    end subroutine
end module
