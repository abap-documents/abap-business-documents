CLASS zabapdoc_cl_adoc_business DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_tier,
             minimum TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             price   TYPE zabapdoc_cl_adoc_einv=>ty_price,
           END OF ty_tier,
           ty_tiers TYPE SORTED TABLE OF ty_tier WITH UNIQUE KEY minimum,
           BEGIN OF ty_balance,
             valid       TYPE abap_bool,
             outstanding TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             credit      TYPE zabapdoc_cl_adoc_einv=>ty_amount,
           END OF ty_balance.

    TYPES: BEGIN OF ty_document,
             kind        TYPE string,
             number      TYPE string,
             reference   TYPE string,
             buyer_order TYPE string,
             sales_order TYPE string,
             shipment    TYPE string,
             preceding   TYPE zabapdoc_cl_adoc_einv=>ty_t_preceding,
             rounding    TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             currency    TYPE string,
             issued      TYPE d,
             due         TYPE d,
             seller      TYPE zabapdoc_cl_adoc_einv=>ty_s_party,
             buyer       TYPE zabapdoc_cl_adoc_einv=>ty_s_party,
             shipping    TYPE zabapdoc_cl_adoc_einv=>ty_s_delivery,
             payment     TYPE zabapdoc_cl_adoc_einv=>ty_s_payment,
             items       TYPE zabapdoc_cl_adoc_einv=>ty_t_line,
             adjustments TYPE zabapdoc_cl_adoc_einv=>ty_t_allowance_charge,
             notes       TYPE zabapdoc_cl_adoc_einv=>ty_t_note,
             attachments TYPE zabapdoc_cl_adoc_einv=>ty_t_attachment,
             "! buyer reference (BT-10)
             buyer_ref   TYPE string,
             "! amount received so far (BT-113)
             paid        TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             "! exemption reasons by tax category and rate; the amounts are calculated anew
             taxes       TYPE zabapdoc_cl_adoc_einv=>ty_t_vat,
           END OF ty_document.

    TYPES: BEGIN OF ty_set,
             invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice,
             xml     TYPE xstring,
             pdf     TYPE xstring,
             word    TYPE xstring,
             html    TYPE string,
             zpl     TYPE string,
             svg     TYPE string,
           END OF ty_set.

    "! The highest qualifying volume tier applies to every unit before the percentage reduction.
    "! A negative quantity or price anywhere in the schedule returns 0.
    CLASS-METHODS price_for
      IMPORTING
        quantity     TYPE zabapdoc_cl_adoc_einv=>ty_quantity
        tiers        TYPE ty_tiers
        discount     TYPE zabapdoc_cl_adoc_einv=>ty_percent DEFAULT 0
      RETURNING
        VALUE(price) TYPE zabapdoc_cl_adoc_einv=>ty_price.

    "! Subtract posted shipments from the original quantities. Invalid input returns an initial document.
    "! Allowances, charges, paid amount and rounding keep the share of what is left.
    CLASS-METHODS remaining
      IMPORTING
        source        TYPE ty_document
        shipped       TYPE zabapdoc_cl_adoc_einv=>ty_t_line
      RETURNING
        VALUE(result) TYPE ty_document.

    "! Apply receipts and credits without converting excess payment to a negative receivable.
    CLASS-METHODS settle
      IMPORTING
        total          TYPE zabapdoc_cl_adoc_einv=>ty_amount
        paid           TYPE zabapdoc_cl_adoc_einv=>ty_amount
        credited       TYPE zabapdoc_cl_adoc_einv=>ty_amount DEFAULT 0
      RETURNING
        VALUE(balance) TYPE ty_balance.

    "! Derive a successor without mutating its predecessor. Empty result means invalid transition.
    CLASS-METHODS successor
      IMPORTING
        source        TYPE ty_document
        kind          TYPE string
        number        TYPE string
      RETURNING
        VALUE(result) TYPE ty_document.

    "! Create a packing slip without prices, reusing the calculated invoice lines.
    CLASS-METHODS packing_slip
      IMPORTING
        invoice       TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
        heading       TYPE string DEFAULT `Packing slip`
      RETURNING
        VALUE(result) TYPE xstring.

    "! Assemble a printable bundle of summary and packing slip.
    CLASS-METHODS print_set
      IMPORTING
        files         TYPE ty_set
        stamp         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE xstring.

    "! Project the shared fields of an invoice. The type code of a credit note gives the kind CREDIT.
    CLASS-METHODS from_invoice
      IMPORTING
        invoice    TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      RETURNING
        VALUE(doc) TYPE ty_document.

    "! Create the files of a document by its kind. An unknown kind returns an initial set.
    CLASS-METHODS compose
      IMPORTING
        doc          TYPE ty_document
        base         TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice OPTIONAL
        brand        TYPE zabapdoc_cl_adoc_brand=>ty_profile OPTIONAL
      RETURNING
        VALUE(files) TYPE ty_set.

    "! Read the XML of a set back and compare it with the invoice of the set.
    CLASS-METHODS verify
      IMPORTING
        files         TYPE ty_set
      RETURNING
        VALUE(issues) TYPE zabapdoc_cl_adoc_checks=>ty_issues.

    "! Recalculate an invoice and create all files. A heading other than Invoice or Credit note creates no XML.
    CLASS-METHODS render
      IMPORTING
        invoice       TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
        heading       TYPE string OPTIONAL
        brand         TYPE zabapdoc_cl_adoc_brand=>ty_profile OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_set.
  PRIVATE SECTION.
    "! Issue date and order reference in one line, without the part that is missing.
    CLASS-METHODS reference_line
      IMPORTING
        invoice       TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      RETURNING
        VALUE(result) TYPE string.

    "! A quantity with the decimals it needs: 2, 2.5
    CLASS-METHODS quantity_text
      IMPORTING
        quantity      TYPE zabapdoc_cl_adoc_einv=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

    "! A text for abap-docx whose tags are text, not markup.
    CLASS-METHODS literal
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! What is left of an amount: all of it less the share of the part that is gone. So the parts add up.
    CLASS-METHODS share_left
      IMPORTING
        amount        TYPE zabapdoc_cl_adoc_einv=>ty_amount
        left          TYPE zabapdoc_cl_adoc_einv=>ty_quantity
        whole         TYPE zabapdoc_cl_adoc_einv=>ty_quantity
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_einv=>ty_amount.

    "! The net amount of the lines of a tax category and rate.
    CLASS-METHODS net_of
      IMPORTING
        lines         TYPE zabapdoc_cl_adoc_einv=>ty_t_line
        category      TYPE string
        rate          TYPE zabapdoc_cl_adoc_einv=>ty_percent
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_einv=>ty_quantity.

    "! Reduce the amounts of the document to the share of the net amounts of its lines that are left.
    CLASS-METHODS reduce_amounts
      IMPORTING
        source TYPE ty_document
      CHANGING
        work   TYPE ty_document.
ENDCLASS.

CLASS zabapdoc_cl_adoc_business IMPLEMENTATION.
  METHOD from_invoice.
    CLEAR doc.
    doc-kind = `INVOICE`.
    doc-number = invoice-number.
    doc-buyer_order = invoice-order_ref.
    doc-sales_order = invoice-sales_order_ref.
    doc-shipment = invoice-despatch_advice_ref.
    doc-preceding = invoice-t_preceding.
    doc-rounding = invoice-totals-rounding.
    doc-currency = invoice-currency.
    doc-issued = invoice-issue_date.
    doc-due = invoice-due_date.
    doc-seller = invoice-seller.
    doc-buyer = invoice-buyer.
    doc-shipping = invoice-delivery.
    doc-payment = invoice-payment.
    doc-items = invoice-t_line.
    doc-adjustments = invoice-t_allowance_charge.
    doc-notes = invoice-t_note.
    doc-attachments = invoice-t_attachment.
    doc-buyer_ref = invoice-buyer_reference.
    doc-paid = invoice-totals-paid.
    doc-taxes = invoice-t_vat.
    " 261 is the self-billed credit note
    IF invoice-type_code = '381' OR invoice-type_code = '261'.
      doc-kind = 'CREDIT'.
    ENDIF.
  ENDMETHOD.

  METHOD compose.
    DATA invoice LIKE base.
    invoice = base.
    DATA title TYPE string.
    invoice-number = doc-number.
    invoice-currency = doc-currency.
    invoice-order_ref = doc-buyer_order.
    invoice-sales_order_ref = doc-sales_order.
    invoice-despatch_advice_ref = doc-shipment.
    invoice-t_preceding = doc-preceding.
    invoice-totals-rounding = doc-rounding.
    invoice-issue_date = doc-issued.
    invoice-due_date = doc-due.
    invoice-seller = doc-seller.
    invoice-buyer = doc-buyer.
    invoice-payment = doc-payment.
    invoice-delivery = doc-shipping.
    invoice-t_line = doc-items.
    invoice-t_note = doc-notes.
    invoice-t_attachment = doc-attachments.
    invoice-t_allowance_charge = doc-adjustments.
    " fields that came later: a document without them leaves them to the base
    IF doc-buyer_ref IS NOT INITIAL.
      invoice-buyer_reference = doc-buyer_ref.
    ENDIF.
    IF doc-taxes IS NOT INITIAL.
      invoice-t_vat = doc-taxes.
    ENDIF.
    " the base of a credit note is the invoice: what was paid for that one does not reduce the credit
    IF doc-paid IS NOT INITIAL OR doc-kind = 'CREDIT'.
      invoice-totals-paid = doc-paid.
    ENDIF.
    CASE doc-kind.
      WHEN 'QUOTE'.
        title = 'Quotation'.
      WHEN 'ORDER'.
        title = 'Order confirmation'.
      WHEN 'DELIVERY'.
        title = 'Delivery note'.
      WHEN 'INVOICE'.
        title = 'Invoice'.
        invoice-type_code = '380'.
      WHEN 'CREDIT'.
        title = 'Credit note'.
        invoice-type_code = '381'.
      WHEN 'PURCHASE'.
        title = 'Purchase order'.
      WHEN 'DUNNING'.
        title = 'Payment demand'.
      WHEN 'RETURN'.
        title = 'Return note'.
      WHEN 'PROFORMA'.
        title = 'Pro forma invoice'.
      WHEN 'REMINDER'.
        title = 'Payment reminder'.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    IF doc-kind = 'DELIVERY' OR doc-kind = 'RETURN'.
      files-invoice = zabapdoc_cl_adoc_einv=>calculate( invoice ).
      files-pdf = packing_slip( invoice = files-invoice heading = title ).
      RETURN.
    ENDIF.
    files = render( invoice = invoice heading = title brand = brand ).
    IF doc-kind <> 'INVOICE' AND doc-kind <> 'CREDIT'.
      CLEAR files-xml.
    ENDIF.
  ENDMETHOD.

  METHOD verify.
    IF files-xml IS INITIAL.
      DATA temp68 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
      CLEAR temp68.
      temp68-severity = `E`.
      temp68-code = `NO_XML`.
      INSERT temp68 INTO TABLE issues.
      RETURN.
    ENDIF.
    DATA x TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    x = zabapdoc_cl_adoc_einv=>read( files-xml ).
    DATA m LIKE files-invoice.
    m = files-invoice.
    DATA temp69 TYPE zabapdoc_cl_adoc_checks=>ty_record.
    CLEAR temp69.
    temp69-number = m-number.
    temp69-currency = m-currency.
    temp69-positions = lines( m-t_line ).
    temp69-net = m-totals-net_total.
    temp69-tax = m-totals-vat_total.
    temp69-gross = m-totals-gross_total.
    DATA temp24 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp24.
    DATA temp25 LIKE LINE OF temp24.
    temp25-format = `XML`.
    temp25-number = x-number.
    temp25-currency = x-currency.
    temp25-positions = lines( x-t_line ).
    temp25-net = x-totals-net_total.
    temp25-tax = x-totals-vat_total.
    temp25-gross = x-totals-gross_total.
    temp25-bytes = xstrlen( files-xml ).
    INSERT temp25 INTO TABLE temp24.
    issues = zabapdoc_cl_adoc_checks=>compare(
      reference = temp69
      documents = temp24 ).
  ENDMETHOD.

  METHOD render.
    DATA model TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    model = zabapdoc_cl_adoc_einv=>calculate( invoice ).
    DATA paragraphs TYPE string_table.
    DATA rows TYPE zabapdoc_cl_adoc_html=>ty_t_rows.
    TYPES: BEGIN OF ty_point,
             category TYPE string,
             amount   TYPE p LENGTH 16 DECIMALS 2,
           END OF ty_point.
    DATA points TYPE STANDARD TABLE OF ty_point WITH DEFAULT KEY.
    result-invoice = model.
    IF heading IS INITIAL OR heading = 'Invoice' OR heading = 'Credit note'.
      result-xml = zabapdoc_cl_adoc_einv=>write( invoice = model profile = zabapdoc_cl_adoc_einv=>profiles-xrechnung ).
    ENDIF.
    DATA title TYPE string.
    title = |{ model-number } / { model-buyer-name }|.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    DATA layout TYPE REF TO zabapdoc_cl_adoc_pdf_layout.
    CREATE OBJECT layout TYPE zabapdoc_cl_adoc_pdf_layout EXPORTING PDF = pdf.
    layout->set_font( font = pdf->font( ) size = 11 ).
    DATA color TYPE string.
    color = `#176657`.
    IF zabapdoc_cl_adoc_brand=>valid( brand ) = abap_true.
      color = brand-primary.
    ENDIF.
    IF brand-header IS NOT INITIAL.
      layout->text( brand-header ).
    ENDIF.
    IF heading IS INITIAL.
      layout->text( `Order summary` )->text( title ).
    ELSE.
      layout->text( heading )->text( title )->text( model-seller-name ).
    ENDIF.
    DATA doc TYPE REF TO zabapdoc_cl_adoc_docx_doc.
    doc = zabapdoc_cl_adoc_docx=>create( ).
    IF heading IS INITIAL.
      doc->heading( `Order confirmation` ).
    ELSE.
      doc->heading( literal( heading ) ).
    ENDIF.
    IF brand-header IS NOT INITIAL.
      INSERT brand-header INTO TABLE paragraphs.
    ENDIF.
    INSERT title INTO TABLE paragraphs.
    IF heading IS NOT INITIAL.
      INSERT model-seller-name INTO TABLE paragraphs.
      DATA origin TYPE string.
      origin = reference_line( model ).
      IF origin IS NOT INITIAL.
        layout->text( origin ).
        INSERT origin INTO TABLE paragraphs.
      ENDIF.
      IF heading = 'Quotation' AND model-due_date IS NOT INITIAL.
        DATA validity TYPE string.
        validity = |Valid until { model-due_date DATE = ISO }|.
        layout->text( validity ).
        INSERT validity INTO TABLE paragraphs.
      ENDIF.
    ENDIF.
    DATA item LIKE LINE OF model-t_line.
    LOOP AT model-t_line INTO item.
      DATA amount TYPE string.
      amount = |{ item-net_amount DECIMALS = 2 NUMBER = RAW } { model-currency }|.
      DATA line TYPE string.
      line = |{ item-id }  { item-name } x { quantity_text( item-quantity ) }  { amount }|.
      layout->text( line ).
      INSERT line INTO TABLE paragraphs.
      DATA temp70 TYPE zabapdoc_cl_adoc_html=>ty_s_row.
      CLEAR temp70.
      temp70-label = item-name.
      temp70-value = amount.
      INSERT temp70 INTO TABLE rows.
      DATA temp71 TYPE ty_point.
      CLEAR temp71.
      temp71-category = item-id.
      temp71-amount = item-net_amount.
      INSERT temp71 INTO TABLE points.
    ENDLOOP.
    DATA temp72 TYPE zabapdoc_cl_adoc_chart=>ty_s_config.
    CLEAR temp72.
    temp72-title = |Net by line / { model-currency }|.
    temp72-type = `BAR`.
    temp72-category = `CATEGORY`.
    DATA temp26 TYPE zabapdoc_cl_adoc_chart=>ty_t_series.
    CLEAR temp26.
    DATA temp27 LIKE LINE OF temp26.
    temp27-field = `AMOUNT`.
    temp27-label = `Net`.
    temp27-color = color.
    INSERT temp27 INTO TABLE temp26.
    temp72-t_series = temp26.
    result-svg = zabapdoc_cl_adoc_chart=>svg( data = points config = temp72 ).
    DATA temp73 TYPE string.
    CASE heading.
      WHEN 'Quotation'.
        temp73 = 'Quotation total'.
      WHEN 'Order confirmation'.
        temp73 = 'Order total'.
      WHEN 'Purchase order'.
        temp73 = 'Purchase total'.
      WHEN 'Pro forma invoice'.
        temp73 = 'Indicative total'.
      WHEN 'Credit note'.
        temp73 = 'Credit total'.
      WHEN 'Payment demand' OR 'Payment reminder'.
        temp73 = 'Outstanding balance'.
      WHEN OTHERS.
        temp73 = 'Amount due'.
    ENDCASE.
    DATA caption LIKE temp73.
    caption = temp73.
    " a total is what the document is worth; what is still open of it is for the other two
    DATA sum LIKE model-totals-due.
    sum = model-totals-due.
    IF caption CP `*total`.
      sum = sum + model-totals-paid.
    ENDIF.
    DATA due TYPE string.
    due = |{ caption } { sum DECIMALS = 2 NUMBER = RAW } { model-currency }|.
    IF heading IS NOT INITIAL.
      DATA summary TYPE string.
      summary = |Net { model-totals-net_total NUMBER = RAW } / VAT { model-totals-vat_total NUMBER = RAW } |
        && model-currency.
      layout->text( summary ).
      INSERT summary INTO TABLE paragraphs.
      IF model-payment-terms IS NOT INITIAL AND ( heading = 'Invoice' OR heading CP 'Payment*' ).
        layout->text( model-payment-terms ).
        INSERT model-payment-terms INTO TABLE paragraphs.
      ENDIF.
    ENDIF.
    layout->text( due ).
    IF brand-footer IS NOT INITIAL.
      layout->text( brand-footer ).
    ENDIF.
    layout->finish( ).
    result-pdf = pdf->render( ).
    INSERT due INTO TABLE paragraphs.
    IF brand-footer IS NOT INITIAL.
      INSERT brand-footer INTO TABLE paragraphs.
    ENDIF.
    DATA part LIKE LINE OF paragraphs.
    LOOP AT paragraphs INTO part.
      doc->paragraph( literal( part ) ).
    ENDLOOP.
    result-word = doc->render( ).
    IF heading IS NOT INITIAL.
      title = |{ heading } / { title }|.
    ENDIF.
    result-html = zabapdoc_cl_adoc_html=>report(
      title        = title
      introduction = model-seller-name
      rows         = rows
      footer       = due ).
    DATA label TYPE REF TO zabapdoc_cl_adoc_label.
    label = zabapdoc_cl_adoc_label=>create( width = 100 height = 50 resolution = 8 ).
    label->text( x = 4 y = 4 height = 4 text = model-number ).
    label->text( x = 4 y = 12 height = 4 text = model-buyer-name ).
    label->barcode( type = `QR` x = 4 y = 20 module = `0.4` data = model-number ).
    result-zpl = label->render( ).
  ENDMETHOD.

  METHOD reference_line.
    IF invoice-issue_date IS INITIAL.
      result = invoice-order_ref.
    ELSEIF invoice-order_ref IS INITIAL.
      result = |{ invoice-issue_date DATE = ISO }|.
    ELSE.
      result = |{ invoice-issue_date DATE = ISO } / { invoice-order_ref }|.
    ENDIF.
  ENDMETHOD.

  METHOD quantity_text.
    result = |{ quantity NUMBER = RAW DECIMALS = 6 }|.
    result = shift_right( val = result sub = `0` ).
    result = shift_right( val = result sub = `.` ).
  ENDMETHOD.

  METHOD literal.
    " abap-docx escapes &, < and > itself, but reads <b> or <br> as markup. An empty tag
    " after each < separates it from what follows: neither is a tag any more
    result = replace( val = text sub = `<` with = `<<i></i>` occ = 0 ).
  ENDMETHOD.

  METHOD packing_slip.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    DATA layout TYPE REF TO zabapdoc_cl_adoc_pdf_layout.
    CREATE OBJECT layout TYPE zabapdoc_cl_adoc_pdf_layout EXPORTING PDF = pdf.
    DATA rows TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_text_row.
    layout->set_font( font = pdf->font( ) size = 11 ).
    layout->text( heading )->text( |{ invoice-number } / { invoice-buyer-name }| ).
    DATA item LIKE LINE OF invoice-t_line.
    LOOP AT invoice-t_line INTO item.
      " a cell of the table is one text: a line break or a tab has no glyph
      DATA name TYPE string.
      name = replace( val = item-name sub = |\r\n| with = ` ` occ = 0 ).
      name = translate( val = name from = |\r\n\t| to = `   ` ).
      DATA temp74 TYPE string_table.
      CLEAR temp74.
      INSERT item-id INTO TABLE temp74.
      INSERT name INTO TABLE temp74.
      DATA temp28 LIKE LINE OF temp74.
      temp28 = |{ quantity_text( item-quantity ) } { item-unit }|.
      INSERT temp28 INTO TABLE temp74.
      INSERT temp74 INTO TABLE rows.
    ENDLOOP.
    DATA temp76 TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_column.
    CLEAR temp76.
    DATA temp77 LIKE LINE OF temp76.
    temp77-title = `ID`.
    INSERT temp77 INTO TABLE temp76.
    temp77-title = `Item`.
    INSERT temp77 INTO TABLE temp76.
    temp77-title = `Quantity`.
    INSERT temp77 INTO TABLE temp76.
    layout->table_text( columns = temp76 rows = rows ).
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.

  METHOD print_set.
    DATA temp78 TYPE zabapdoc_cl_adoc_pdf=>ty_sources.
    CLEAR temp78.
    DATA temp79 LIKE LINE OF temp78.
    temp79-content = files-pdf.
    INSERT temp79 INTO TABLE temp78.
    temp79-content = packing_slip( files-invoice ).
    INSERT temp79 INTO TABLE temp78.
    result = zabapdoc_cl_adoc_pdf=>assemble(
      sources = temp78
      stamp   = stamp ).
  ENDMETHOD.

  METHOD successor.
    IF number IS INITIAL OR source-number IS INITIAL OR number = source-number.
      RETURN.
    ENDIF.
    CASE source-kind.
      WHEN 'QUOTE'.
        IF kind <> 'ORDER'.
          RETURN.
        ENDIF.
      WHEN 'ORDER' OR 'PURCHASE'.
        IF kind <> 'DELIVERY' AND kind <> 'PROFORMA' AND kind <> 'INVOICE'.
          RETURN.
        ENDIF.
      WHEN 'DELIVERY'.
        IF kind <> 'INVOICE' AND kind <> 'RETURN'.
          RETURN.
        ENDIF.
      WHEN 'PROFORMA'.
        IF kind <> 'INVOICE'.
          RETURN.
        ENDIF.
      WHEN 'INVOICE'.
        IF kind <> 'CREDIT' AND kind <> 'REMINDER'.
          RETURN.
        ENDIF.
      WHEN 'REMINDER'.
        IF kind <> 'DUNNING'.
          RETURN.
        ENDIF.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    result = source.
    result-kind = kind.
    result-reference = source-number.
    CASE source-kind.
      WHEN 'ORDER'.
        result-sales_order = source-number.
      WHEN 'PURCHASE'.
        result-buyer_order = source-number.
      WHEN 'DELIVERY'.
        result-shipment = source-number.
      WHEN 'INVOICE'.
        DATA temp80 TYPE zabapdoc_cl_adoc_einv=>ty_s_preceding.
        CLEAR temp80.
        temp80-number = source-number.
        temp80-issue_date = source-issued.
        INSERT temp80 INTO TABLE result-preceding.
    ENDCASE.
    result-number = number.
    IF kind = 'REMINDER' OR kind = 'DUNNING'.
      " the buyer still pays the invoice, under its reference
      IF result-payment-remittance IS INITIAL.
        result-payment-remittance = source-number.
      ENDIF.
    ELSE.
      result-payment-remittance = number.
    ENDIF.
    IF kind = 'CREDIT'.
      CLEAR result-paid.
    ENDIF.
  ENDMETHOD.

  METHOD price_for.
    IF quantity <= 0 OR discount < 0 OR discount > 100.
      RETURN.
    ENDIF.
    DATA tier LIKE LINE OF tiers.
    LOOP AT tiers INTO tier.
      IF tier-price < 0 OR tier-minimum < 0.
        CLEAR price.
        RETURN.
      ENDIF.
      IF tier-minimum <= quantity.
        price = tier-price * ( 100 - discount ) / 100.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD remaining.
    DATA work LIKE source.
    work = source.
    DATA ids TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    FIELD-SYMBOLS <line> LIKE LINE OF work-items.
    LOOP AT work-items ASSIGNING <line>.
      IF <line>-id IS INITIAL OR <line>-quantity <= 0.
        RETURN.
      ENDIF.
      INSERT <line>-id INTO TABLE ids.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
    ENDLOOP.
    DATA part LIKE LINE OF shipped.
    LOOP AT shipped INTO part.
      READ TABLE work-items ASSIGNING <line> WITH KEY id = part-id.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      IF part-unit <> <line>-unit OR part-quantity <= 0 OR part-quantity > <line>-quantity.
        RETURN.
      ENDIF.
      <line>-quantity = <line>-quantity - part-quantity.
      CLEAR <line>-net_amount.
    ENDLOOP.
    IF shipped IS NOT INITIAL.
      reduce_amounts( EXPORTING source = source CHANGING work = work ).
    ENDIF.
    DELETE work-items WHERE quantity = 0.
    IF work-items IS INITIAL.
      " also where the lines have no price to share the amounts by
      CLEAR: work-adjustments, work-paid, work-rounding.
    ENDIF.
    result = work.
  ENDMETHOD.

  METHOD share_left.
    result = amount.
    IF whole = 0.
      RETURN.
    ENDIF.
    DATA temp81 TYPE zabapdoc_cl_adoc_einv=>ty_amount.
    temp81 = amount * ( whole - left ) / whole.
    DATA gone LIKE temp81.
    gone = temp81.
    result = amount - gone.
  ENDMETHOD.

  METHOD net_of.
    DATA line LIKE LINE OF lines.
    LOOP AT lines INTO line WHERE vat_category = category AND vat_rate = rate.
      result = result + line-net_amount.
    ENDLOOP.
  ENDMETHOD.

  METHOD reduce_amounts.
    " the amounts of source: an allowance can be given by base and percentage alone
    DATA temp82 TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    CLEAR temp82.
    temp82-t_line = source-items.
    temp82-t_allowance_charge = source-adjustments.
    DATA before TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    before = zabapdoc_cl_adoc_einv=>calculate( temp82 ).
    FIELD-SYMBOLS <line> LIKE LINE OF work-items.
    LOOP AT work-items ASSIGNING <line>.
      DATA old TYPE zabapdoc_cl_adoc_einv=>ty_s_line.
      FIELD-SYMBOLS <temp29> LIKE LINE OF before-t_line.
      DATA temp30 LIKE sy-tabix.
      temp30 = sy-tabix.
      READ TABLE before-t_line INDEX sy-tabix ASSIGNING <temp29>.
      sy-tabix = temp30.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      old = <temp29>.
      IF <line>-quantity = old-quantity.
        CONTINUE.
      ENDIF.
      <line>-t_allowance_charge = old-t_allowance_charge.
      FIELD-SYMBOLS <part> LIKE LINE OF <line>-t_allowance_charge.
      LOOP AT <line>-t_allowance_charge ASSIGNING <part>.
        <part>-amount = share_left( amount = <part>-amount left = <line>-quantity whole = old-quantity ).
        <part>-base_amount = share_left( amount = <part>-base_amount left = <line>-quantity whole = old-quantity ).
      ENDLOOP.
      " calculate( ) would make an amount again of the base and the percentage
      DELETE <line>-t_allowance_charge WHERE amount = 0.
    ENDLOOP.
    DATA temp83 TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    CLEAR temp83.
    temp83-t_line = work-items.
    DATA after TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    after = zabapdoc_cl_adoc_einv=>calculate( temp83 ).
    work-adjustments = before-t_allowance_charge.
    FIELD-SYMBOLS <adjustment> LIKE LINE OF work-adjustments.
    LOOP AT work-adjustments ASSIGNING <adjustment>.
      " by the lines of the same tax rate, so that the taxable amount of a rate keeps its sign
      DATA whole TYPE zabapdoc_cl_adoc_einv=>ty_quantity.
      whole = net_of(
        lines    = before-t_line
        category = <adjustment>-vat_category
        rate     = <adjustment>-vat_rate ).
      DATA left TYPE zabapdoc_cl_adoc_einv=>ty_quantity.
      left = net_of(
        lines    = after-t_line
        category = <adjustment>-vat_category
        rate     = <adjustment>-vat_rate ).
      <adjustment>-amount = share_left( amount = <adjustment>-amount left = left whole = whole ).
      <adjustment>-base_amount = share_left( amount = <adjustment>-base_amount left = left whole = whole ).
    ENDLOOP.
    DATA temp84 TYPE zabapdoc_cl_adoc_einv=>ty_quantity.
    temp84 = after-totals-line_total.
    DATA temp31 TYPE zabapdoc_cl_adoc_einv=>ty_quantity.
    temp31 = before-totals-line_total.
    work-paid = share_left(
      amount = source-paid
      left   = temp84
      whole  = temp31 ).
    DATA temp85 TYPE zabapdoc_cl_adoc_einv=>ty_quantity.
    temp85 = after-totals-line_total.
    DATA temp32 TYPE zabapdoc_cl_adoc_einv=>ty_quantity.
    temp32 = before-totals-line_total.
    work-rounding = share_left(
      amount = source-rounding
      left   = temp85
      whole  = temp32 ).
    DELETE work-adjustments WHERE amount = 0.
  ENDMETHOD.

  METHOD settle.
    IF total < 0 OR paid < 0 OR credited < 0.
      RETURN.
    ENDIF.
    balance-valid = abap_true.
    balance-outstanding = total - paid - credited.
    IF balance-outstanding < 0.
      balance-credit = 0 - balance-outstanding.
      CLEAR balance-outstanding.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
