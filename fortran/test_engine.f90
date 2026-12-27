program test_engine
    use engine
    use ieee_arithmetic, only: ieee_is_finite
    implicit none
    logical :: degrees
    character(80) :: error
    real(dp) :: value

    degrees = .true.
    call ok('2+3*4',14.0_dp)
    call ok('(2+3)*4',20.0_dp)
    call ok('2^3^2',512.0_dp)
    call ok('-2^2',-4.0_dp)
    call ok('2^-2^2',0.0625_dp)
    call ok('(-2)^3',-8.0_dp)
    call ok('1e-3*1000',1.0_dp)
    call ok('1.25D+03/5',250.0_dp)
    call ok('5D-3*200',1.0_dp)
    call ok('.5d-220',5e-221_dp)
    call ok(' +.3 + 1. - Ans ', -1.7_dp)
    call ok('sin(30)',.5_dp)
    call ok('asin(.5)',30.0_dp)
    call ok('acos(-1)',180.0_dp)
    call ok('atan(1)',45.0_dp)
    call ok('tan(-45)',-1.0_dp)
    call ok('log10(1000)',3.0_dp)
    call ok('ln(e)',1.0_dp)
    call ok('EXP(ln(3))',3.0_dp)
    call ok('sqrt(sq(-5)) * inv(5)',1.0_dp)
    call ok('0!',1.0_dp)
    call ok('5!',120.0_dp)
    call ok('-3!^2',-36.0_dp)
    call bad('')
    call bad('3 junk')
    call bad('3 4')
    call bad('4..0')
    call bad('5d+')
    call bad('1e -2')
    call bad('2+')
    call bad('(*)')
    call bad('((5)')
    call bad(')5(')
    call bad('4)')
    call bad('()')
    call bad('sin(5')
    call bad('NaN')
    call bad('system(4)')
    call bad(repeat('1',limit+1))
    call bad(repeat('-',limit-1)//'2')
    call bad(repeat('(',60)//'5'//repeat(')',60))
    call bad('1/0')
    call bad('inv(0)')
    call bad('0^-1')
    call bad('0^0')
    call bad('(-2)^.5')
    call bad('(-2)!')
    call bad('2.5!')
    call bad('171!')
    call bad('sqrt(-2)')
    call bad('ln(0)')
    call bad('log10(-4)')
    call bad('asin(1.1)')
    call bad('acos(-1.1)')
    call bad('tan(90)')
    call bad('tan(-270)')
    call bad('exp(900)')
    call bad('1e500')
    call bad('10^500')
    call bad('1d308*5')
    call bad('1d-400')
    call bad('1d-300/1d300')
    degrees = .false.
    call bad('tan(pi/2)')
    call bad('tan(-3*pi/2)')
    call ok('cos(pi)',-1.0_dp)
    call ok('asin(1)',pi/2)
    call ok('sin(acos(0))',1.0_dp)
    print '(a)', 'Engine tests passed'
contains
    subroutine ok(input, expected)
        character(*), intent(in) :: input
        real(dp), intent(in) :: expected
        call calculate(input, degrees, 3.0_dp, value, error)
        if (error /= '' .or. .not. ieee_is_finite(value) .or. &
            abs(value-expected) > 1.0e-13_dp*abs(expected)) then
            print *, input, ' got ', value, ' expected ', expected, trim(error)
            error stop
        end if
    end subroutine

    subroutine bad(input)
        character(*), intent(in) :: input
        call calculate(input, degrees, 3.0_dp, value, error)
        if (error == '') error stop 'Accepted '//input
    end subroutine
end program
