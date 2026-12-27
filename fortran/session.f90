module session
    use engine
    implicit none
    private
    public :: instrument, record, rows, readout, formatted, continuation, char_count
    integer, parameter :: rows = 6
    type record
        character(limit) :: text = ''
        logical :: degrees = .true.
        real(dp) :: value = 0
    end type
    type instrument
        type(record) :: ledger(rows)
        integer :: count = 0
        logical :: committed = .false., degrees = .true., scientific = .false.
        real(dp) :: ans = 0
        character(80) :: error = ''
    contains
        procedure :: submit, edit
    end type
contains
    subroutine edit(self)
        class(instrument), intent(inout) :: self
        self%committed = .false.
        self%error = ''
    end subroutine

    subroutine submit(self, text)
        class(instrument), intent(inout) :: self
        character(*), intent(in) :: text
        character(limit) :: expression
        real(dp) :: result

        ! Enter can repeat the same input under a newly selected angle unit.
        if (self%committed .and. (self%ledger(1)%degrees .eqv. self%degrees)) return
        self%committed = .false.
        if (len(text) > limit) then
            self%error = 'Input exceeds 256 bytes'
            return
        end if
        expression = ascii_input(text)
        call calculate(trim(expression), self%degrees, self%ans, result, self%error)
        if (self%error /= '') return
        self%ans = result
        self%committed = .true.
        self%ledger(2:) = self%ledger(:rows-1)
        self%ledger(1) = record(expression, self%degrees, result)
        self%count = self%count+1
    end subroutine

    ! GtkEditable positions count Unicode characters. Count UTF-8 lead bytes.
    integer function char_count(text)
        character(*), intent(in) :: text
        integer :: i
        char_count = 0
        do i = 1, len(text)
            if (iand(ichar(text(i:i)),192) /= 128) char_count = char_count+1
        end do
    end function

    ! Accept pasted key legends and keep fixed-width output ASCII.
    function ascii_input(text) result(out)
        character(*), intent(in) :: text
        character(limit) :: out
        character(3), parameter :: symbols(*) = ['−', '× ', '÷ ', 'π ', achar(9)//'  ']
        character(2), parameter :: codes(*) = ['- ', '* ', '/ ', 'pi', '  ']
        integer :: i, pos, width
        out = text
        do i = 1, size(symbols)
            width = len_trim(symbols(i))
            do
                pos = index(out, symbols(i)(:width))
                if (pos == 0) exit
                out = out(:pos-1)//codes(i)(:max(1,len_trim(codes(i))))//out(pos+width:)
            end do
        end do
    end function

    ! Prefix for new input while the previous readout is latched.
    function continuation(token) result(prefix)
        character(*), intent(in) :: token
        character(:), allocatable :: prefix

        prefix = ''
        if (index('+-*/^!', token) > 0) prefix = 'Ans'
    end function

    ! Fixed columns for the output log. ES always reserves three exponent digits.
    function formatted(value) result(field)
        real(dp), intent(in) :: value
        character(17) :: field
        write(field,'(rn,sp,es17.9e3)') value
        field(13:13) = 'D'
    end function

    ! Use the rounded ES exponent to choose the number of fractional places.
    subroutine readout(value, scientific, mantissa, exponent)
        real(dp), intent(in) :: value
        logical, intent(in) :: scientific
        character(*), intent(out) :: mantissa, exponent
        character(17) :: field
        character(20) :: descriptor
        integer :: power, endpos

        field = formatted(value)
        mantissa = field(:12)
        exponent = field(13:)
        read(field(14:),'(i4)') power
        if (scientific .or. power < -3 .or. power >= 10) return
        write(descriptor,'("(rn,sp,f15.",i0,")")') 9-power
        write(field,descriptor) value
        if (index(field,'*') > 0) return
        field = adjustl(field)
        endpos = len_trim(field)
        do while (field(endpos:endpos) == '0')
            endpos = endpos-1
        end do
        if (field(endpos:endpos) == '.') endpos = endpos-1
        mantissa = field(:endpos)
        exponent = ''
    end subroutine
end module
