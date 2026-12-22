CLASS zabapdoc_cl_adoc_business DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_document,
             kind TYPE string, number TYPE string, reference TYPE string, currency TYPE string,
             issued TYPE d, due TYPE d, seller TYPE zabapdoc_cl_adoc_einv=>ty_s_party,
             buyer TYPE zabapdoc_cl_adoc_einv=>ty_s_party,
             shipping TYPE zabapdoc_cl_adoc_einv=>ty_s_delivery,
             payment TYPE zabapdoc_cl_adoc_einv=>ty_s_payment,
             items TYPE zabapdoc_cl_adoc_einv=>ty_t_line,
             adjustments TYPE zabapdoc_cl_adoc_einv=>ty_t_allowance_charge,
             notes TYPE zabapdoc_cl_adoc_einv=>ty_t_note,
             attachments TYPE zabapdoc_cl_adoc_einv=>ty_t_attachment,
           END OF ty_document.


    TYPES: BEGIN OF ty_set,
             invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice,
             xml TYPE xstring,
             pdf TYPE xstring,
             word TYPE xstring,
             html TYPE string,
             zpl TYPE string,
             svg TYPE string,
           END OF ty_set.
    "! Create a packing slip without prices, reusing the calculated invoice lines.
    CLASS-METHODS packing_slip IMPORTING invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice heading TYPE string DEFAULT `Packing slip`
      RETURNING VALUE(result) TYPE xstring.
    "! Assemble a printable bundle of summary and packing slip.
    CLASS-METHODS print_set IMPORTING files TYPE ty_set stamp TYPE string OPTIONAL RETURNING VALUE(result) TYPE xstring.
    CLASS-METHODS from_invoice IMPORTING invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      RETURNING VALUE(doc) TYPE ty_document.
    CLASS-METHODS compose IMPORTING doc TYPE ty_document
      base TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice OPTIONAL
      brand TYPE zabapdoc_cl_adoc_brand=>ty_profile OPTIONAL
      RETURNING VALUE(files) TYPE ty_set.
    CLASS-METHODS verify IMPORTING files TYPE ty_set RETURNING VALUE(issues) TYPE zabapdoc_cl_adoc_checks=>ty_issues.
    CLASS-METHODS render IMPORTING invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      heading TYPE string OPTIONAL brand TYPE zabapdoc_cl_adoc_brand=>ty_profile OPTIONAL
      RETURNING VALUE(result) TYPE ty_set.
ENDCLASS.

CLASS zabapdoc_cl_adoc_business IMPLEMENTATION.
  METHOD from_invoice.
    CLEAR doc.
    doc-kind = `INVOICE`.
    doc-number = invoice-number.
    doc-reference = invoice-order_ref.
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
    IF invoice-type_code = '381'. doc-kind = 'CREDIT'. ENDIF.
  ENDMETHOD.

  METHOD compose.
    DATA invoice LIKE base.
    invoice = base.
    invoice-number = doc-number. invoice-currency = doc-currency. invoice-order_ref = doc-reference.
    invoice-issue_date = doc-issued. invoice-due_date = doc-due.
    invoice-seller = doc-seller. invoice-buyer = doc-buyer. invoice-payment = doc-payment.
    invoice-delivery = doc-shipping. invoice-t_line = doc-items. invoice-t_note = doc-notes.
    invoice-t_attachment = doc-attachments. invoice-t_allowance_charge = doc-adjustments.
    DATA title TYPE string.
    CASE doc-kind.
      WHEN 'QUOTE'. title = 'Quotation'.
      WHEN 'ORDER'. title = 'Order confirmation'.
      WHEN 'DELIVERY'. title = 'Delivery note'.
      WHEN 'INVOICE'. title = 'Invoice'. invoice-type_code = '380'.
      WHEN 'CREDIT'. title = 'Credit note'. invoice-type_code = '381'.
      WHEN 'PURCHASE'. title = 'Purchase order'.
      WHEN 'DUNNING'. title = 'Payment demand'.
      WHEN 'RETURN'. title = 'Return note'.
      WHEN 'PROFORMA'. title = 'Pro forma invoice'.
      WHEN 'REMINDER'. title = 'Payment reminder'.
      WHEN OTHERS. RETURN.
    ENDCASE.
    IF doc-kind = 'DELIVERY' OR doc-kind = 'RETURN'.
      files-invoice = zabapdoc_cl_adoc_einv=>calculate( invoice ).
      files-pdf = packing_slip( invoice = files-invoice heading = title ).
      RETURN.
    ENDIF.
    files = render( invoice = invoice heading = title brand = brand ).
    IF doc-kind <> 'INVOICE' AND doc-kind <> 'CREDIT'. CLEAR files-xml. ENDIF.
  ENDMETHOD.

  METHOD verify.
    IF files-xml IS INITIAL.
      DATA temp5 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
      CLEAR temp5.
      temp5-severity = `E`.
      temp5-code = `NO_XML`.
      INSERT temp5 INTO TABLE issues.
      RETURN.
    ENDIF.
    DATA x TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    x = zabapdoc_cl_adoc_einv=>read( files-xml ).
    DATA m LIKE files-invoice.
    m = files-invoice.
    DATA temp6 TYPE zabapdoc_cl_adoc_checks=>ty_record.
    CLEAR temp6.
    temp6-number = m-number.
    temp6-currency = m-currency.
    temp6-positions = lines( m-t_line ).
    temp6-net = m-totals-net_total.
    temp6-tax = m-totals-vat_total.
    temp6-gross = m-totals-gross_total.
    DATA temp1 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-format = `XML`.
    temp2-number = x-number.
    temp2-currency = x-currency.
    temp2-positions = lines( x-t_line ).
    temp2-net = x-totals-net_total.
    temp2-tax = x-totals-vat_total.
    temp2-gross = x-totals-gross_total.
    temp2-bytes = xstrlen( files-xml ).
    INSERT temp2 INTO TABLE temp1.
    issues = zabapdoc_cl_adoc_checks=>compare(
      reference = temp6
      documents = temp1 ).
  ENDMETHOD.

  METHOD render.
    DATA model TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    model = zabapdoc_cl_adoc_einv=>calculate( invoice ).
    result-invoice = model.
    IF heading IS INITIAL OR heading = 'Invoice' OR heading = 'Credit note'.
      result-xml = zabapdoc_cl_adoc_einv=>write( invoice = model profile = zabapdoc_cl_adoc_einv=>profiles-xrechnung ).
    ENDIF.
    DATA title TYPE string.
    title = |{ model-number } / { model-buyer-name }|.
    DATA total TYPE string.
    total = |{ model-totals-due DECIMALS = 2 NUMBER = RAW } { model-currency }|.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    DATA layout TYPE REF TO zabapdoc_cl_adoc_pdf_layout.
    CREATE OBJECT layout TYPE zabapdoc_cl_adoc_pdf_layout EXPORTING PDF = pdf.
    layout->set_font( font = pdf->font( ) size = 11 ).
    DATA color TYPE string.
    color = `#176657`.
    IF zabapdoc_cl_adoc_brand=>valid( brand ) = abap_true.
      color = brand-primary.
      IF brand-header IS NOT INITIAL. layout->text( brand-header ). ENDIF.
    ENDIF.
    IF heading IS INITIAL.
      layout->text( `Order summary` )->text( title ).
    ELSE.
      layout->text( heading )->text( title )->text( model-seller-name )->text( |{ model-issue_date DATE = ISO } / { model-order_ref }| ).
    ENDIF.
    DATA doc TYPE REF TO zabapdoc_cl_adoc_docx_doc.
    doc = zabapdoc_cl_adoc_docx=>create( ).
    IF heading IS INITIAL.
      doc->heading( `Order confirmation` ).
    ELSE.
      doc->heading( heading ).
    ENDIF.
    DATA paragraphs TYPE string_table.
    INSERT title INTO TABLE paragraphs.
    DATA rows TYPE zabapdoc_cl_adoc_html=>ty_t_rows.
    TYPES: BEGIN OF ty_point,
             category TYPE string,
             amount TYPE p LENGTH 16 DECIMALS 2,
           END OF ty_point.
    DATA points TYPE STANDARD TABLE OF ty_point WITH DEFAULT KEY.
    DATA item LIKE LINE OF model-t_line.
    LOOP AT model-t_line INTO item.
      DATA amount TYPE string.
      amount = |{ item-net_amount DECIMALS = 2 NUMBER = RAW } { model-currency }|.
      DATA line TYPE string.
      line = |{ item-id }  { item-name } x { item-quantity STYLE = SIMPLE }  { amount }|.
      layout->text( line ).
      INSERT line INTO TABLE paragraphs.
      DATA temp7 TYPE zabapdoc_cl_adoc_html=>ty_s_row.
      CLEAR temp7.
      temp7-label = item-name.
      temp7-value = amount.
      INSERT temp7 INTO TABLE rows.
      DATA temp8 TYPE ty_point.
      CLEAR temp8.
      temp8-category = item-id.
      temp8-amount = item-net_amount.
      INSERT temp8 INTO TABLE points.
    ENDLOOP.
    DATA temp9 TYPE zabapdoc_cl_adoc_chart=>ty_s_config.
    CLEAR temp9.
    temp9-title = |Net by line / { model-currency }|.
    temp9-type = `BAR`.
    temp9-category = `CATEGORY`.
    DATA temp3 TYPE zabapdoc_cl_adoc_chart=>ty_t_series.
    CLEAR temp3.
    DATA temp4 LIKE LINE OF temp3.
    temp4-field = `AMOUNT`.
    temp4-label = `Net`.
    temp4-color = color.
    INSERT temp4 INTO TABLE temp3.
    temp9-t_series = temp3.
    result-svg = zabapdoc_cl_adoc_chart=>svg( data = points config = temp9 ).
    DATA due TYPE string.
    due = |Amount due { total }|.
    IF heading IS NOT INITIAL.
      DATA summary TYPE string.
      summary = |Net { model-totals-net_total NUMBER = RAW } / VAT { model-totals-vat_total NUMBER = RAW } { model-currency }|.
      layout->text( summary ).
      INSERT summary INTO TABLE paragraphs.
      IF model-payment-terms IS NOT INITIAL. layout->text( model-payment-terms ). ENDIF.
    ENDIF.
    layout->text( due ).
    IF brand-footer IS NOT INITIAL. layout->text( brand-footer ). ENDIF.
    layout->finish( ).
    result-pdf = pdf->render( ).
    INSERT due INTO TABLE paragraphs.
    DATA part LIKE LINE OF paragraphs.
    LOOP AT paragraphs INTO part.
      part = replace( val = part sub = `&` with = `&amp;` occ = 0 ).
      part = replace( val = part sub = `<` with = `&lt;` occ = 0 ).
      part = replace( val = part sub = `>` with = `&gt;` occ = 0 ).
      doc->paragraph( part ).
    ENDLOOP.
    result-word = doc->render( ).
    IF heading IS NOT INITIAL. title = |{ heading } / { title }|. ENDIF.
    result-html = zabapdoc_cl_adoc_html=>report( title = title introduction = model-seller-name rows = rows footer = due ).
    DATA label TYPE REF TO zabapdoc_cl_adoc_label.
    label = zabapdoc_cl_adoc_label=>create( width = 100 height = 50 resolution = 8 ).
    label->text( x = 4 y = 4 height = 4 text = model-number ).
    label->text( x = 4 y = 12 height = 4 text = model-buyer-name ).
    label->barcode( type = `QR` x = 4 y = 20 module = `0.4` data = model-number ).
    result-zpl = label->render( ).
  ENDMETHOD.

  METHOD packing_slip.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    DATA layout TYPE REF TO zabapdoc_cl_adoc_pdf_layout.
    CREATE OBJECT layout TYPE zabapdoc_cl_adoc_pdf_layout EXPORTING PDF = pdf.
    layout->set_font( font = pdf->font( ) size = 11 ).
    layout->text( heading )->text( |{ invoice-number } / { invoice-buyer-name }| ).
    DATA rows TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_text_row.
    DATA item LIKE LINE OF invoice-t_line.
    LOOP AT invoice-t_line INTO item.
      DATA temp10 TYPE string_table.
      CLEAR temp10.
      INSERT item-id INTO TABLE temp10.
      INSERT item-name INTO TABLE temp10.
      DATA temp5 LIKE LINE OF temp10.
      temp5 = |{ item-quantity STYLE = SIMPLE } { item-unit }|.
      INSERT temp5 INTO TABLE temp10.
      INSERT temp10 INTO TABLE rows.
    ENDLOOP.
    DATA temp12 TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_column.
    CLEAR temp12.
    DATA temp13 LIKE LINE OF temp12.
    temp13-title = `ID`.
    INSERT temp13 INTO TABLE temp12.
    temp13-title = `Item`.
    INSERT temp13 INTO TABLE temp12.
    temp13-title = `Quantity`.
    INSERT temp13 INTO TABLE temp12.
    layout->table_text( columns = temp12 rows = rows ).
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.
  METHOD print_set.
    DATA temp14 TYPE zabapdoc_cl_adoc_pdf=>ty_sources.
    CLEAR temp14.
    DATA temp15 LIKE LINE OF temp14.
    temp15-content = files-pdf.
    INSERT temp15 INTO TABLE temp14.
    temp15-content = packing_slip( files-invoice ).
    INSERT temp15 INTO TABLE temp14.
    result = zabapdoc_cl_adoc_pdf=>assemble( sources = temp14 stamp = stamp ).
  ENDMETHOD.
ENDCLASS.
