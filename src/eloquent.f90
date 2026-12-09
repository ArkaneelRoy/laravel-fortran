module eloquent
    use, intrinsic :: iso_c_binding, only: c_int, c_char, c_null_char
    use, intrinsic :: iso_fortran_env, only: int64
    use c_sockets, only: lf_mkdir_p, lf_unlink
    implicit none
    private

    public :: User_all, User_find, User_create, User_delete, User_seed
    public :: USER_DB_FILE, USER_NAME_LEN, USER_EMAIL_LEN
    public :: USER_TIME_LEN, USER_JSON_REC_MAX, USER_ALL_JSON_MAX

    integer, parameter :: USER_NAME_LEN = 60
    integer, parameter :: USER_EMAIL_LEN = 120
    integer, parameter :: USER_TIME_LEN = 26
    integer, parameter :: USER_JSON_REC_MAX = 512
    integer, parameter :: USER_ALL_JSON_MAX = 32768
    character(len=*), parameter :: USER_DB_FILE = 'storage/database.dat'

    integer, parameter :: USER_RECL = 4 + 4 + USER_NAME_LEN + USER_EMAIL_LEN + &
                                   USER_TIME_LEN

contains

    function User_all() result(json)
        character(len=USER_ALL_JSON_MAX) :: json

        integer :: unit, total, i, used
        integer :: user_id, active
        character(len=USER_NAME_LEN) :: name
        character(len=USER_EMAIL_LEN) :: email
        character(len=USER_TIME_LEN) :: created_at
        character(len=USER_JSON_REC_MAX) :: rec
        logical :: ok, ok_open

        json = '[]'
        call db_open(unit, .false., ok_open)
        if (.not. ok_open) return

        total = record_count(unit)
        json = '['
        used = 1
        do i = 1, total
            call read_record(unit, i, user_id, active, name, email, created_at, ok)
            if (.not. ok) exit
            if (active /= 1) cycle
            rec = record_json(user_id, name, email, created_at)
            if (used > 1) then
                if (used + 1 + len_trim(rec) >= USER_ALL_JSON_MAX - 1) exit
                json = json(1:used) // ','
                used = used + 1
            end if
            if (used + len_trim(rec) >= USER_ALL_JSON_MAX - 1) exit
            json = json(1:used) // rec(1:len_trim(rec))
            used = used + len_trim(rec)
        end do
        json = json(1:used) // ']'
        close(unit)
    end function User_all

    subroutine User_find(user_id, json, found)
        integer, intent(in) :: user_id
        character(len=USER_JSON_REC_MAX), intent(out) :: json
        logical, intent(out) :: found

        integer :: unit, total, i, rec_id, active
        character(len=USER_NAME_LEN) :: name
        character(len=USER_EMAIL_LEN) :: email
        character(len=USER_TIME_LEN) :: created_at
        logical :: ok, ok_open

        json = ''
        found = .false.
        call db_open(unit, .false., ok_open)
        if (.not. ok_open) return

        total = record_count(unit)
        do i = 1, total
            call read_record(unit, i, rec_id, active, name, email, created_at, ok)
            if (.not. ok) exit
            if (rec_id == user_id .and. active == 1) then
                json = record_json(rec_id, name, email, created_at)
                found = .true.
                exit
            end if
        end do
        close(unit)
    end subroutine User_find

    function User_create(name, email) result(new_id)
        character(len=*), intent(in) :: name
        character(len=*), intent(in) :: email
        integer :: new_id

        integer :: unit, total, ios
        logical :: ok_open

        call db_open(unit, .true., ok_open)
        if (.not. ok_open) then
            new_id = -1
            return
        end if
        total = record_count(unit)
        new_id = total + 1
        write(unit, rec=total + 1, iostat=ios) new_id, 1, &
            pad_field(name, USER_NAME_LEN), pad_field(email, USER_EMAIL_LEN), &
            timestamp_now()
        if (ios /= 0) new_id = -1
        close(unit)
    end function User_create

    function User_delete(user_id) result(deleted)
        integer, intent(in) :: user_id
        logical :: deleted

        integer :: unit, total, i, rec_id, active, ios
        character(len=USER_NAME_LEN) :: name
        character(len=USER_EMAIL_LEN) :: email
        character(len=USER_TIME_LEN) :: created_at
        logical :: ok, ok_open

        deleted = .false.
        call db_open(unit, .false., ok_open)
        if (.not. ok_open) return

        total = record_count(unit)
        do i = 1, total
            call read_record(unit, i, rec_id, active, name, email, created_at, ok)
            if (.not. ok) exit
            if (rec_id == user_id .and. active == 1) then
                write(unit, rec=i, iostat=ios) rec_id, 0, name, email, created_at
                deleted = ios == 0
                exit
            end if
        end do
        close(unit)
    end function User_delete

    function User_seed() result(seeded)
        integer :: seeded, unit
        logical :: ok_open

        if (lf_mkdir_p('storage' // c_null_char) /= 0) then
            seeded = 0
            return
        end if
        if (lf_unlink(trim(USER_DB_FILE) // c_null_char) /= 0) then
            seeded = 0
            return
        end if
        call db_open(unit, .true., ok_open)
        if (.not. ok_open) then
            seeded = 0
            return
        end if
        close(unit)

        seeded = 0
        if (seed_one('John Backus', 'john.backus@ibm.com') > 0) &
            seeded = seeded + 1
        if (seed_one('Grace Hopper', 'grace.hopper@navy.mil') > 0) &
            seeded = seeded + 1
        if (seed_one('Ada Lovelace', 'ada.lovelace@maths.ox.ac.uk') > 0) &
            seeded = seeded + 1
    end function User_seed

    function seed_one(name, email) result(new_id)
        character(len=*), intent(in) :: name
        character(len=*), intent(in) :: email
        integer :: new_id

        new_id = User_create(name, email)
    end function seed_one

    subroutine db_open(unit, create, ok_open)
        integer, intent(out) :: unit
        logical, intent(in) :: create
        logical, intent(out) :: ok_open

        logical :: exists
        integer :: ios

        unit = -1
        ok_open = .false.
        inquire(file=USER_DB_FILE, exist=exists)
        if (exists) then
            open(newunit=unit, file=USER_DB_FILE, access='direct', &
                 form='unformatted', recl=USER_RECL, status='old', iostat=ios)
            ok_open = ios == 0
            return
        end if
        if (.not. create) return
        if (lf_mkdir_p('storage' // c_null_char) /= 0) return
        open(newunit=unit, file=USER_DB_FILE, access='direct', &
             form='unformatted', recl=USER_RECL, status='new', iostat=ios)
        if (ios /= 0) then
            open(newunit=unit, file=USER_DB_FILE, access='direct', &
                 form='unformatted', recl=USER_RECL, status='old', iostat=ios)
        end if
        ok_open = ios == 0
    end subroutine db_open

    function record_count(unit) result(total)
        integer, intent(in) :: unit
        integer :: total

        integer(int64) :: file_bytes

        total = 0
        inquire(unit=unit, size=file_bytes)
        if (file_bytes <= 0_int64) return
        total = int(file_bytes / int(USER_RECL, int64))
    end function record_count

    subroutine read_record(unit, rec_no, user_id, active, name, email, &
                           created_at, ok)
        integer, intent(in) :: unit
        integer, intent(in) :: rec_no
        integer, intent(out) :: user_id, active
        character(len=USER_NAME_LEN), intent(out) :: name
        character(len=USER_EMAIL_LEN), intent(out) :: email
        character(len=USER_TIME_LEN), intent(out) :: created_at
        logical, intent(out) :: ok

        integer :: ios

        read(unit, rec=rec_no, iostat=ios) user_id, active, name, email, created_at
        ok = ios == 0
    end subroutine read_record

    function record_json(user_id, name, email, created_at) result(json)
        integer, intent(in) :: user_id
        character(len=*), intent(in) :: name
        character(len=*), intent(in) :: email
        character(len=*), intent(in) :: created_at
        character(len=USER_JSON_REC_MAX) :: json

        character(len=16) :: id_text
        character(len=2 * USER_NAME_LEN) :: name_esc
        character(len=2 * USER_EMAIL_LEN) :: email_esc

        write(id_text, '(I0)') user_id
        name_esc = json_escape(name(1:len_trim(name)))
        email_esc = json_escape(email(1:len_trim(email)))
        json = '{"id":' // trim(id_text) // &
               ',"name":"' // name_esc(1:len_trim(name_esc)) // &
               '","email":"' // email_esc(1:len_trim(email_esc)) // &
               '","created_at":"' // created_at(1:len_trim(created_at)) // '"}'
    end function record_json

    function json_escape(text) result(escaped)
        character(len=*), intent(in) :: text
        character(len=2 * len(text)) :: escaped

        integer :: i, used
        character(len=1) :: ch

        escaped = ''
        used = 0
        do i = 1, len_trim(text)
            ch = text(i:i)
            if (ch == '"' .or. ch == '\') then
                if (used + 2 > len(escaped)) exit
                used = used + 1
                escaped(used:used) = '\'
                used = used + 1
                escaped(used:used) = ch
            else
                if (used + 1 > len(escaped)) exit
                used = used + 1
                escaped(used:used) = ch
            end if
        end do
    end function json_escape

    function pad_field(text, field_len) result(padded)
        character(len=*), intent(in) :: text
        integer, intent(in) :: field_len
        character(len=field_len) :: padded

        if (len(text) > field_len) then
            padded = text(1:field_len)
        else
            padded = text
        end if
    end function pad_field

    function timestamp_now() result(stamp)
        character(len=USER_TIME_LEN) :: stamp

        integer :: values(8)
        character(len=10) :: date_part
        character(len=9) :: time_part

        call date_and_time(values=values)
        write(date_part, '(I4.4,a,I2.2,a,I2.2)') &
            values(1), '-', values(2), '-', values(3)
        write(time_part, '(I2.2,a,I2.2,a,I2.2,a)') &
            values(5), ':', values(6), ':', values(7), 'Z'
        stamp = date_part // 'T' // time_part
    end function timestamp_now
end module eloquent
