identification division.
program-id. idx-transfer.

environment division.
input-output section.
file-control.
    select xref-flat assign to "cardxref.in"
        organization is sequential.
    select account-flat assign to ACCTSEQ
        organization is sequential.
    select category-flat assign to TCATSEQ
        organization is sequential.
    select transaction-flat assign to "TRANSACT.dat"
        organization is sequential.

    select xref-index assign to XREFFILE
        organization is indexed access mode is dynamic
        record key is xref-key.
    select account-index assign to ACCTFILE
        organization is indexed access mode is dynamic
        record key is account-key.
    select category-index assign to TCATBALF
        organization is indexed access mode is dynamic
        record key is category-key.
    select transaction-index assign to TRANFILE
        organization is indexed access mode is dynamic
        record key is transaction-key.

data division.
file section.
fd xref-flat.
01 xref-flat-record pic x(50).
fd account-flat.
01 account-flat-record pic x(300).
fd category-flat.
01 category-flat-record pic x(50).
fd transaction-flat.
01 transaction-flat-record pic x(350).

fd xref-index.
01 xref-record.
    05 xref-key pic x(16).
    05 filler pic x(34).
fd account-index.
01 account-record.
    05 account-key pic 9(11).
    05 filler pic x(289).
fd category-index.
01 category-record.
    05 category-key.
        10 category-account pic 9(11).
        10 category-type pic x(2).
        10 category-code pic 9(4).
    05 filler pic x(33).
fd transaction-index.
01 transaction-record.
    05 transaction-key pic x(16).
    05 filler pic x(334).

working-storage section.
01 transfer-mode pic x(16).
01 at-eof pic 9.

procedure division.
    accept transfer-mode from command-line
    evaluate transfer-mode
        when "load"
            perform load-indexes
        when "export"
            perform export-indexes
        when other
            display "Usage: idx-transfer load|export" upon syserr
            move 1 to return-code
    end-evaluate
    goback.

load-indexes.
    open input xref-flat output xref-index
    move 0 to at-eof
    perform until at-eof = 1
        read xref-flat
            at end move 1 to at-eof
            not at end write xref-record from xref-flat-record
        end-read
    end-perform
    close xref-flat xref-index

    open input account-flat output account-index
    move 0 to at-eof
    perform until at-eof = 1
        read account-flat
            at end move 1 to at-eof
            not at end write account-record from account-flat-record
        end-read
    end-perform
    close account-flat account-index

    open input category-flat output category-index
    move 0 to at-eof
    perform until at-eof = 1
        read category-flat
            at end move 1 to at-eof
            not at end write category-record from category-flat-record
        end-read
    end-perform
    close category-flat category-index.

export-indexes.
    open input transaction-index output transaction-flat
    move 0 to at-eof
    perform until at-eof = 1
        read transaction-index next record
            at end move 1 to at-eof
            not at end write transaction-flat-record from transaction-record
        end-read
    end-perform
    close transaction-index transaction-flat

    open input account-index output account-flat
    move 0 to at-eof
    perform until at-eof = 1
        read account-index next record
            at end move 1 to at-eof
            not at end write account-flat-record from account-record
        end-read
    end-perform
    close account-index account-flat

    open input category-index output category-flat
    move 0 to at-eof
    perform until at-eof = 1
        read category-index next record
            at end move 1 to at-eof
            not at end write category-flat-record from category-record
        end-read
    end-perform
    close category-index category-flat.
