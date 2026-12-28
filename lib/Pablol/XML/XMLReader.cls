block-level on error undo, throw.
using Progress.Lang.*.
using Pablol.XML.*.
class Pablol.XML.XMLReader:
    define variable h-childref-aux as handle no-undo.
    define variable h-noderef-aux  as handle no-undo.

    define public property Document        as handle    no-undo get. private set.
    define public property DocumentElement as handle    no-undo get. private set.

    define public property NamespacePrefix as character no-undo
        get:
            if valid-handle(DocumentElement)
            then return DocumentElement:namespace-prefix.
        end.

    constructor private XMLReader(
        input h-document-par as handle
    ):
        _Initialize().
        assign Document = h-document-par.
    end constructor.

    constructor XMLReader(
        input ds-file-path-par as character,
        input lg-validate-par  as logical
    ):
        _Initialize().
        Read(ds-file-path-par, lg-validate-par).
    end constructor.

    constructor XMLReader(
        input lc-file-par     as longchar,
        input lg-validate-par as logical
    ):
        _Initialize().
        Read(lc-file-par, lg-validate-par).
    end constructor.

    constructor XMLReader(
        input ptr-file-par    as memptr,
        input lg-validate-par as logical
    ):
        _Initialize().
        Read(ptr-file-par, lg-validate-par).
    end constructor.

    constructor XMLReader(
        input ds-file-path-par as character
    ):
        _Initialize().
        Read(ds-file-path-par).
    end constructor.

    constructor XMLReader(
        input lc-file-par as longchar
    ):
        _Initialize().
        Read(lc-file-par).
    end constructor.

    constructor XMLReader(
        input ptr-file-par as memptr
    ):
        _Initialize().
        Read(ptr-file-par).
    end constructor.

    method private void _Initialize():
        create x-document Document.
        create x-noderef DocumentElement.
        create x-noderef h-noderef-aux.
        create x-noderef h-childref-aux.
    end method.

    method private void _Finalize():
        if valid-handle(Document)
        then delete object Document.

        if valid-handle(DocumentElement)
        then delete object DocumentElement.

        if valid-handle(h-noderef-aux)
        then delete object h-noderef-aux.

        if valid-handle(h-childref-aux)
        then delete object h-childref-aux.
    end method.

    method public XMLReader Read(
        input ds-file-path-par as character
    ):
        Read(ds-file-path-par, false).
    end method.

    method public XMLReader Read(
        input lc-file-par as longchar
    ):
        Read(lc-file-par, false).
    end method.

    method public XMLReader Read(
        input ptr-file-par as memptr
    ):
        Read(ptr-file-par, false).
    end method.

    method public XMLReader Read(
        input ds-file-path-par as character,
        input lg-validate-par  as logical
    ):
        Document:load("file", ds-file-path-par, lg-validate-par).
        _ReadDocumentElement().
        return this-object.
    end method.

    method public XMLReader Read(
        input lc-file-par     as longchar,
        input lg-validate-par as logical
    ):
        Document:load("longchar", lc-file-par, lg-validate-par).
        _ReadDocumentElement().
        return this-object.
    end method.

    method public XMLReader Read(
        input ptr-file-par    as memptr,
        input lg-validate-par as logical
    ):
        Document:load("memptr", ptr-file-par, lg-validate-par).
        _ReadDocumentElement().
        return this-object.
    end method.

    method private void _ReadDocumentElement():
        if valid-handle(Document)
        then do:
            Document:get-document-element(DocumentElement).
        end.
    end method.

    method public logical HasPath(
        input ds-path-par as character
    ):
        assign h-noderef-aux = _GetHandleByPath(ds-path-par) no-error.

        if error-status:error
        then return false.

        return valid-handle(h-noderef-aux).
    end method.

    method public integer GetChildCount(
        input ds-path-par as character
    ):
        assign h-noderef-aux = _GetHandleByPath(ds-path-par).

        return int(truncate(h-noderef-aux:num-children / 2, 0)).
    end method.

    method public character GetCharacter(
        input ds-path-par as character
    ):
        assign h-noderef-aux = _GetHandleByPath(ds-path-par).

        h-noderef-aux:get-child(h-childref-aux, 1).


        if h-noderef-aux:num-children  <> 1
        or h-childref-aux:num-children <> 0
        or h-childref-aux:subtype      <> "text"
        then undo, throw new AppError("Path does not point to a text object: " + ds-path-par, -1).

        return h-childref-aux:node-value.
    end method.

    method public integer GetInteger(
        input ds-path-par as character
    ):
        return int(GetCharacter(ds-path-par)).
    end method.

    method public int64 GetInt64(
        input ds-path-par as character
    ):
        return int64(GetCharacter(ds-path-par)).
    end method.

    method public decimal GetDecimal(
        input ds-path-par as character
    ):
        return decimal(GetCharacter(ds-path-par)).
    end method.

    method public logical GetLogical(
        input ds-path-par as character
    ):
        return logical(GetCharacter(ds-path-par)).
    end method.

    method public date GetDate(
        input ds-path-par as character
    ):
        return date(GetCharacter(ds-path-par)).
    end method.

    method public datetime GetDateTime(
        input ds-path-par as character
    ):
        return datetime(GetCharacter(ds-path-par)).
    end method.

    method public handle ToQuery():
        define variable h-query-aux as handle no-undo.
        define variable h-table-aux as handle no-undo.

        assign h-table-aux = ToTempTable().

        create query h-query-aux.
        h-query-aux:set-buffers(h-table-aux:default-buffer-handle).
        h-query-aux:query-prepare("FOR EACH " + h-table-aux:name).
        h-query-aux:query-open().

        return h-query-aux.
    end method.

    method public handle ToTempTable():
        return ToTempTable("/").
    end method.

    method public handle ToTempTable(
        input ds-separator-par as character
    ):
        define variable h-table-aux as handle no-undo.

        create temp-table h-table-aux.
        h-table-aux:add-new-field("key",     "CHARACTER").
        h-table-aux:add-new-field("content", "CHARACTER").
        h-table-aux:temp-table-prepare("key-value-pairs").

        _ToTempTable(h-table-aux, DocumentElement, "", ds-separator-par).

        return h-table-aux.
    end method.

    method private void _ToTempTable(
        input h-table-par      as handle,
        input h-node-par       as handle,
        input ds-prefix-aux    as character,
        input ds-separator-par as character
    ):
        define variable h-child-aux  as handle    no-undo.
        define variable i-child-aux  as integer   no-undo.
        define variable ds-key-aux   as character no-undo.
        define variable ds-value-aux as character no-undo.

        create x-noderef h-child-aux.

        do i-child-aux = 1 to h-node-par:num-children:
            h-node-par:get-child(h-child-aux, i-child-aux).
            assign ds-key-aux = ds-prefix-aux + (
                    if ds-prefix-aux <> "" and h-child-aux:local-name <> ""
                    then ds-separator-par
                    else ""
                )
                + h-child-aux:local-name.

            assign ds-value-aux = trim(h-child-aux:node-value).

            if ds-value-aux <> ""
            then do:
                h-table-par:default-buffer-handle:buffer-create().
                assign h-table-par::key     = ds-key-aux
                       h-table-par::content = ds-value-aux.
                next.
            end.

            _ToTempTable(
                h-table-par,
                h-child-aux,
                ds-key-aux,
                ds-separator-par
            ).
        end.
    end method.

    method public character GetContentHash():
        return GetContentHash("").
    end method.

    method public character GetContentHash(
        input ds-ignore-path-par as character
    ):
        define variable lc-content-aux  as longchar no-undo.
        define variable ptr-content-aux as memptr   no-undo.
        define variable h-query-aux     as handle   no-undo.
        define variable h-buffer-aux    as handle   no-undo.
        define variable ds-hash-aux     as character no-undo.

        assign h-query-aux  = ToQuery()
               h-buffer-aux = h-query-aux:get-buffer-handle(1).

        h-query-aux:get-first().
        do while not h-query-aux:query-off-end:
            if lookup(h-buffer-aux::key, ds-ignore-path-par) = 0
            then assign lc-content-aux = lc-content-aux + h-buffer-aux::content.

            h-query-aux:get-next().
        end.

        copy-lob from lc-content-aux to ptr-content-aux no-convert.

        assign ds-hash-aux = string(hex-encode(md5-digest(ptr-content-aux))).

        return ds-hash-aux.

        finally:
            if valid-handle(h-query-aux)
            then do:
                h-query-aux:query-close().
                delete object h-query-aux.
            end.

            if valid-handle(h-buffer-aux:table-handle)
            then do:
                delete object h-buffer-aux:table-handle.
            end.

            set-size(ptr-content-aux) = 0.
        end finally.
    end method.

    method private handle _GetHandleByPath(
        input ds-path-par as character
    ):
        define variable ds-path-segment-aux as character no-undo.
        define variable i-segment-aux       as integer   no-undo.
        define variable h-node-aux          as handle    no-undo.
        define variable h-child-aux         as handle    no-undo.
        define variable nr-entries-aux      as integer   no-undo.
        define variable i-node-aux          as integer   no-undo.
        define variable nr-int-value-aux    as integer   no-undo.
        define variable lg-found-aux        as logical   no-undo.

        assign nr-entries-aux = num-entries(ds-path-par, "/").

        create x-noderef h-node-aux.
        create x-noderef h-child-aux.

        Document:get-document-element(h-node-aux).

        do i-segment-aux = 1 to nr-entries-aux:
            assign ds-path-segment-aux = _NormalizeSegmentPath(entry(i-segment-aux, ds-path-par, "/"))
                   nr-int-value-aux    = ?.

            assign nr-int-value-aux = int(ds-path-segment-aux) no-error.

            if nr-int-value-aux <> ?
            then do:
                if nr-int-value-aux < 1 or nr-int-value-aux > int(truncate(h-node-aux:num-children / 2, 0))
                then undo, throw new AppError("Path not found: " + ds-path-par, -1).

                h-node-aux:get-child(h-node-aux, nr-int-value-aux * 2).
                assign lg-found-aux  = (i-segment-aux = nr-entries-aux).
                next.
            end.

            do i-node-aux = 1 to h-node-aux:num-children:
                h-node-aux:get-child(h-child-aux, i-node-aux).

                if h-child-aux:local-name = ds-path-segment-aux
                then do:
                    h-node-aux:get-child(h-node-aux, i-node-aux).
                    assign lg-found-aux  = (i-segment-aux = nr-entries-aux).
                    leave.
                end.
            end.
        end.

        if not lg-found-aux
        then undo, throw new AppError("Path not found: " + ds-path-par, -1).

        return h-node-aux.

        finally:
            if valid-object(h-child-aux)
            then delete object h-child-aux.
        end finally.
    end method.

    method private character _NormalizeSegmentPath(
        input ds-segment-path-par as character
    ):
        assign ds-segment-path-par = trim(ds-segment-path-par).

        if ds-segment-path-par = ""
        or ds-segment-path-par = ?
        then undo, throw new AppError("Path segment must not be null or empty", -1).

        if substring(ds-segment-path-par, 1, 1) = "<"
        then assign ds-segment-path-par = substring(ds-segment-path-par, 2).

        if substring(ds-segment-path-par, length(ds-segment-path-par), 1) = ">"
        then assign ds-segment-path-par = substring(ds-segment-path-par, 1, length(ds-segment-path-par) - 1).

        if num-entries(ds-segment-path-par, ":") > 1
           and NamespacePrefix <> ""
           and substring(ds-segment-path-par, 1, index(ds-segment-path-par, ":") - 1) = NamespacePrefix
        then assign ds-segment-path-par = substring(ds-segment-path-par, index(ds-segment-path-par, ":") + 1).

        return ds-segment-path-par.
    end method.

    method public override Object Clone():
        return new XMLReader(Document).
    end method.

    destructor XMLReader():
        _Finalize().
    end destructor.
end class.
