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
        Initialize_().
        assign Document = h-document-par.
    end constructor.

    constructor XMLReader(
        input ds-file-path-par as character,
        input lg-validate-par  as logical
    ):
        Initialize_().
        Read(ds-file-path-par, lg-validate-par).
    end constructor.

    constructor XMLReader(
        input lc-file-par     as longchar,
        input lg-validate-par as logical
    ):
        Initialize_().
        Read(lc-file-par, lg-validate-par).
    end constructor.

    constructor XMLReader(
        input ptr-file-par    as memptr,
        input lg-validate-par as logical
    ):
        Initialize_().
        Read(ptr-file-par, lg-validate-par).
    end constructor.

    constructor XMLReader(
        input ds-file-path-par as character
    ):
        Initialize_().
        Read(ds-file-path-par).
    end constructor.

    constructor XMLReader(
        input lc-file-par as longchar
    ):
        Initialize_().
        Read(lc-file-par).
    end constructor.

    constructor XMLReader(
        input ptr-file-par as memptr
    ):
        Initialize_().
        Read(ptr-file-par).
    end constructor.

    method private void Initialize_():
        create x-document Document.
        create x-noderef DocumentElement.
        create x-noderef h-noderef-aux.
        create x-noderef h-childref-aux.
    end method.

    method private void Finalize_():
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
        ReadDocumentElement_().
        return this-object.
    end method.

    method public XMLReader Read(
        input lc-file-par     as longchar,
        input lg-validate-par as logical
    ):
        Document:load("longchar", lc-file-par, lg-validate-par).
        ReadDocumentElement_().
        return this-object.
    end method.

    method public XMLReader Read(
        input ptr-file-par    as memptr,
        input lg-validate-par as logical
    ):
        Document:load("memptr", ptr-file-par, lg-validate-par).
        ReadDocumentElement_().
        return this-object.
    end method.

    method private void ReadDocumentElement_():
        if valid-handle(Document)
        then do:
            Document:get-document-element(DocumentElement).
        end.
    end method.

    method public logical HasPath(
        input ds-path-par as character
    ):
        assign h-noderef-aux = GetHandleByPath_(ds-path-par) no-error.

        if error-status:error
        then return false.

        return valid-handle(h-noderef-aux).
    end method.

    method public character GetCharacter(
        input ds-path-par as character
    ):
        assign h-noderef-aux = GetHandleByPath_(ds-path-par).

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

    method private handle GetHandleByPath_(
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
            assign ds-path-segment-aux = NormalizeSegmentPath_(entry(i-segment-aux, ds-path-par, "/"))
                   nr-int-value-aux    = ?.

            assign nr-int-value-aux = int(ds-path-segment-aux) no-error.

            if nr-int-value-aux <> ?
            then do:
                if nr-int-value-aux < 1 or nr-int-value-aux > h-node-aux:num-children
                then undo, throw new AppError("Path not found: " + ds-path-par, -1).

                h-node-aux:get-child(h-node-aux, nr-int-value-aux).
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

    method private character NormalizeSegmentPath_(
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
        Finalize_().
    end destructor.
end class.
