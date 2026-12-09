module http_parser
    use http_types, only: request, LF_CRLF, LF_MAX_METHOD, LF_MAX_PATH, &
                          LF_MAX_QUERY, LF_MAX_HEADERS, LF_MAX_HEADER, LF_MAX_BODY
    implicit none
    private

    public :: parse_request, to_upper, header_lookup, json_string_value

contains

    subroutine parse_request(raw, req, ok)
        character(len=*), intent(in) :: raw
        type(request), intent(out) :: req
        logical, intent(out) :: ok

        integer :: head_end, line_end, pos, last, sp1, sp2, qpos, tlen, body_len
        character(len=LF_MAX_METHOD + LF_MAX_PATH + LF_MAX_QUERY + 32) :: line
        character(len=LF_MAX_PATH + LF_MAX_QUERY + 8) :: target

        ok = .false.

        head_end = index(raw, LF_CRLF // LF_CRLF)
        if (head_end <= 0) return

        line_end = index(raw(1:head_end), LF_CRLF)
        if (line_end <= 0) return
        last = line_end - 1
        if (last <= 0 .or. last > len(line)) return
        line = raw(1:last)

        sp1 = index(line(1:last), ' ')
        sp2 = index(line(1:last), ' ', back=.true.)
        if (sp1 <= 1 .or. sp2 <= sp1 + 1) return
        if (sp1 - 1 > LF_MAX_METHOD .or. sp2 - sp1 - 1 > len(target)) return
        req%method = to_upper(line(1:sp1 - 1))

        target = line(sp1 + 1:sp2 - 1)
        tlen = sp2 - sp1 - 1
        qpos = index(target(1:tlen), '?')
        if (qpos > 0) then
            if (qpos - 1 > LF_MAX_PATH .or. tlen - qpos > LF_MAX_QUERY) return
            req%path = target(1:qpos - 1)
            req%query_string = target(qpos + 1:tlen)
        else
            if (tlen > LF_MAX_PATH) return
            req%path = target(1:tlen)
        end if

        pos = line_end + 2
        do while (pos < head_end)
            last = index(raw(pos:head_end - 1), LF_CRLF)
            if (last <= 0) then
                last = head_end - pos
                if (last <= 0 .or. last > len(line)) exit
                line = raw(pos:pos + last - 1)
                pos = head_end
            else
                last = last - 1
                if (last <= 0 .or. last > len(line)) exit
                line = raw(pos:pos + last - 1)
                pos = pos + last + 2
            end if
            call store_header(req, line(1:last))
        end do

        body_len = len(raw) - head_end - 3
        if (body_len > 0) then
            if (body_len > LF_MAX_BODY) body_len = LF_MAX_BODY
            req%body = raw(head_end + 4:head_end + 3 + body_len)
        end if

        ok = .true.
    end subroutine parse_request

    subroutine store_header(req, piece)
        type(request), intent(inout) :: req
        character(len=*), intent(in) :: piece

        integer :: colon
        character(len=LF_MAX_HEADER) :: name, value

        colon = index(piece, ':')
        if (colon <= 1 .or. colon - 1 > LF_MAX_HEADER) return
        name = to_upper(piece(1:colon - 1))
        value = adjustl(piece(colon + 1:))
        if (req%header_count >= LF_MAX_HEADERS) return
        req%header_count = req%header_count + 1
        req%header_names(req%header_count) = name
        req%header_values(req%header_count) = value
    end subroutine store_header

    function header_lookup(raw, wanted) result(value)
        character(len=*), intent(in) :: raw
        character(len=*), intent(in) :: wanted
        character(len=LF_MAX_HEADER) :: value

        integer :: head_end, pos, last
        character(len=LF_MAX_METHOD + LF_MAX_PATH + LF_MAX_QUERY + LF_MAX_HEADER + 16) :: line
        character(len=LF_MAX_HEADER) :: name

        value = ''
        head_end = index(raw, LF_CRLF // LF_CRLF)
        if (head_end <= 0) return

        pos = index(raw(1:head_end), LF_CRLF) + 2
        do while (pos < head_end)
            last = index(raw(pos:head_end - 1), LF_CRLF)
            if (last <= 0) then
                last = head_end - pos
                if (last <= 0 .or. last > len(line)) exit
                line = raw(pos:pos + last - 1)
                pos = head_end
            else
                last = last - 1
                if (last <= 0 .or. last > len(line)) exit
                line = raw(pos:pos + last - 1)
                pos = pos + last + 2
            end if
            if (index(line(1:last), ':') > 1) then
                name = to_upper(line(1:index(line(1:last), ':') - 1))
                if (trim(name) == trim(to_upper(wanted))) then
                    value = adjustl(line(index(line(1:last), ':') + 1:last))
                    return
                end if
            end if
        end do
    end function header_lookup

    subroutine json_string_value(raw, key, value, found)
        character(len=*), intent(in) :: raw
        character(len=*), intent(in) :: key
        character(len=LF_MAX_HEADER), intent(out) :: value
        logical, intent(out) :: found

        integer :: scan_from, hit, colon, vstart, vend, i, bs, used
        character(len=1) :: ch

        value = ''
        found = .false.
        scan_from = 1

        do
            hit = index(raw(scan_from:), '"' // trim(key) // '"')
            if (hit == 0) return
            hit = scan_from + hit - 1
            colon = hit + len_trim(key) + 2
            do while (colon <= len(raw) .and. raw(colon:colon) == ' ')
                colon = colon + 1
            end do
            if (colon > len(raw) .or. raw(colon:colon) /= ':') then
                scan_from = hit + 1
                cycle
            end if
            colon = colon + 1
            do while (colon <= len(raw) .and. raw(colon:colon) == ' ')
                colon = colon + 1
            end do
            if (colon > len(raw) .or. raw(colon:colon) /= '"') return
            vstart = colon + 1
            vend = 0
            bs = 0
            do i = vstart, len(raw)
                ch = raw(i:i)
                if (ch == '\') then
                    bs = bs + 1
                else if (ch == '"' .and. mod(bs, 2) == 0) then
                    vend = i - 1
                    exit
                else
                    bs = 0
                end if
            end do
            if (vend == 0) return
            if (vend - vstart + 1 > LF_MAX_HEADER) return
            used = 0
            i = vstart
            do while (i <= vend)
                ch = raw(i:i)
                if (ch == '\' .and. i < vend) then
                    if (raw(i + 1:i + 1) == '"' .or. raw(i + 1:i + 1) == '\') then
                        i = i + 1
                        ch = raw(i:i)
                    end if
                end if
                used = used + 1
                value(used:used) = ch
                i = i + 1
            end do
            found = .true.
            return
        end do
    end subroutine json_string_value

    pure function to_upper(text) result(upper)
        character(len=*), intent(in) :: text
        character(len=len(text)) :: upper
        integer :: i, code

        do i = 1, len(text)
            code = iachar(text(i:i))
            if (code >= iachar('a') .and. code <= iachar('z')) then
                upper(i:i) = achar(code - 32)
            else
                upper(i:i) = text(i:i)
            end if
        end do
    end function to_upper
end module http_parser
