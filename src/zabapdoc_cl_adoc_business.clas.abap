CLASS zabapdoc_cl_adoc_business DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.


    TYPES: BEGIN OF ty_tier,
             minimum TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             price TYPE zabapdoc_cl_adoc_einv=>ty_price,
           END OF ty_tier,
           ty_tiers TYPE SORTED TABLE OF ty_tier WITH UNIQUE KEY minimum,
           BEGIN OF ty_balance,
             valid TYPE abap_bool,
             outstanding TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             credit TYPE zabapdoc_cl_adoc_einv=>ty_amount,
           END OF ty_balance.
    "! The highest qualifying volume tier applies to every unit before the percentage reduction.
    CLASS-METHODS price_for IMPORTING quantity TYPE zabapdoc_cl_adoc_einv=>ty_quantity
      tiers TYPE ty_tiers discount TYPE zabapdoc_cl_adoc_einv=>ty_percent DEFAULT 0
      RETURNING VALUE(price) TYPE zabapdoc_cl_adoc_einv=>ty_price.
    "! Subtract posted shipments from the original quantities. Invalid input returns an initial document.
    CLASS-METHODS remaining IMPORTING source TYPE ty_document shipped TYPE zabapdoc_cl_adoc_einv=>ty_t_line
      RETURNING VALUE(result) TYPE ty_document.
    "! Apply receipts and credits without converting excess payment to a negative receivable.
    CLASS-METHODS settle IMPORTING total TYPE zabapdoc_cl_adoc_einv=>ty_amount
      paid TYPE zabapdoc_cl_adoc_einv=>ty_amount credited TYPE zabapdoc_cl_adoc_einv=>ty_amount DEFAULT 0
      RETURNING VALUE(balance) TYPE ty_balance.

    "! Derive a successor without mutating its predecessor. Empty result means invalid transition.
    CLASS-METHODS successor IMPORTING source TYPE ty_document kind TYPE string number TYPE string
      RETURNING VALUE(result) TYPE ty_document.

    TYPES: BEGIN OF ty_document,
             kind TYPE string, number TYPE string, reference TYPE string, buyer_order TYPE string, sales_order TYPE string, shipment TYPE string,
             preceding TYPE zabapdoc_cl_adoc_einv=>ty_t_preceding, rounding TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             currency TYPE string,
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
    IF invoice-type_code = '381'. doc-kind = 'CREDIT'. ENDIF.
  ENDMETHOD.

  METHOD compose.
    DATA invoice LIKE base.
    invoice = base.
    invoice-number = doc-number. invoice-currency = doc-currency. invoice-order_ref = doc-buyer_order.
    invoice-sales_order_ref = doc-sales_order.
    invoice-despatch_advice_ref = doc-shipment.
    invoice-t_preceding = doc-preceding.
    invoice-totals-rounding = doc-rounding.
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
      DATA temp14 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
      CLEAR temp14.
      temp14-severity = `E`.
      temp14-code = `NO_XML`.
      INSERT temp14 INTO TABLE issues.
      RETURN.
    ENDIF.
    DATA x TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    x = zabapdoc_cl_adoc_einv=>read( files-xml ).
    DATA m LIKE files-invoice.
    m = files-invoice.
    DATA temp15 TYPE zabapdoc_cl_adoc_checks=>ty_record.
    CLEAR temp15.
    temp15-number = m-number.
    temp15-currency = m-currency.
    temp15-positions = lines( m-t_line ).
    temp15-net = m-totals-net_total.
    temp15-tax = m-totals-vat_total.
    temp15-gross = m-totals-gross_total.
    DATA temp3 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp3.
    DATA temp4 LIKE LINE OF temp3.
    temp4-format = `XML`.
    temp4-number = x-number.
    temp4-currency = x-currency.
    temp4-positions = lines( x-t_line ).
    temp4-net = x-totals-net_total.
    temp4-tax = x-totals-vat_total.
    temp4-gross = x-totals-gross_total.
    temp4-bytes = xstrlen( files-xml ).
    INSERT temp4 INTO TABLE temp3.
    issues = zabapdoc_cl_adoc_checks=>compare(
      reference = temp15
      documents = temp3 ).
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
    IF brand-header IS NOT INITIAL. INSERT brand-header INTO TABLE paragraphs. ENDIF.
    INSERT title INTO TABLE paragraphs.
    IF heading IS NOT INITIAL.
      INSERT model-seller-name INTO TABLE paragraphs.
      DATA temp16 LIKE LINE OF paragraphs.
      temp16 = |{ model-issue_date DATE = ISO } / { model-order_ref }|.
      INSERT temp16 INTO TABLE paragraphs.
      IF heading = 'Quotation'.
        DATA validity TYPE string.
        validity = |Valid until { model-due_date DATE = ISO }|.
        layout->text( validity ).
        INSERT validity INTO TABLE paragraphs.
      ENDIF.
    ENDIF.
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
      DATA temp17 TYPE zabapdoc_cl_adoc_html=>ty_s_row.
      CLEAR temp17.
      temp17-label = item-name.
      temp17-value = amount.
      INSERT temp17 INTO TABLE rows.
      DATA temp18 TYPE ty_point.
      CLEAR temp18.
      temp18-category = item-id.
      temp18-amount = item-net_amount.
      INSERT temp18 INTO TABLE points.
    ENDLOOP.
    DATA temp19 TYPE zabapdoc_cl_adoc_chart=>ty_s_config.
    CLEAR temp19.
    temp19-title = |Net by line / { model-currency }|.
    temp19-type = `BAR`.
    temp19-category = `CATEGORY`.
    DATA temp5 TYPE zabapdoc_cl_adoc_chart=>ty_t_series.
    CLEAR temp5.
    DATA temp6 LIKE LINE OF temp5.
    temp6-field = `AMOUNT`.
    temp6-label = `Net`.
    temp6-color = color.
    INSERT temp6 INTO TABLE temp5.
    temp19-t_series = temp5.
    result-svg = zabapdoc_cl_adoc_chart=>svg( data = points config = temp19 ).
    DATA temp20 TYPE string.
    CASE heading.
      WHEN 'Quotation'.
        temp20 = 'Quotation total'.
      WHEN 'Order confirmation'.
        temp20 = 'Order total'.
      WHEN 'Purchase order'.
        temp20 = 'Purchase total'.
      WHEN 'Pro forma invoice'.
        temp20 = 'Indicative total'.
      WHEN 'Credit note'.
        temp20 = 'Credit total'.
      WHEN 'Payment demand' OR 'Payment reminder'.
        temp20 = 'Outstanding balance'.
      WHEN OTHERS.
        temp20 = 'Amount due'.
    ENDCASE.
    DATA caption LIKE temp20.
    caption = temp20.
    DATA due TYPE string.
    due = |{ caption } { total }|.
    IF heading IS NOT INITIAL.
      DATA summary TYPE string.
      summary = |Net { model-totals-net_total NUMBER = RAW } / VAT { model-totals-vat_total NUMBER = RAW } { model-currency }|.
      layout->text( summary ).
      INSERT summary INTO TABLE paragraphs.
      IF model-payment-terms IS NOT INITIAL AND ( heading = 'Invoice' OR heading CP 'Payment*' ).
        layout->text( model-payment-terms ).
        INSERT model-payment-terms INTO TABLE paragraphs.
      ENDIF.
    ENDIF.
    layout->text( due ).
    IF brand-footer IS NOT INITIAL. layout->text( brand-footer ). ENDIF.
    layout->finish( ).
    result-pdf = pdf->render( ).
    INSERT due INTO TABLE paragraphs.
    IF brand-footer IS NOT INITIAL. INSERT brand-footer INTO TABLE paragraphs. ENDIF.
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
      DATA temp21 TYPE string_table.
      CLEAR temp21.
      INSERT item-id INTO TABLE temp21.
      INSERT item-name INTO TABLE temp21.
      DATA temp7 LIKE LINE OF temp21.
      temp7 = |{ item-quantity STYLE = SIMPLE } { item-unit }|.
      INSERT temp7 INTO TABLE temp21.
      INSERT temp21 INTO TABLE rows.
    ENDLOOP.
    DATA temp23 TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_column.
    CLEAR temp23.
    DATA temp24 LIKE LINE OF temp23.
    temp24-title = `ID`.
    INSERT temp24 INTO TABLE temp23.
    temp24-title = `Item`.
    INSERT temp24 INTO TABLE temp23.
    temp24-title = `Quantity`.
    INSERT temp24 INTO TABLE temp23.
    layout->table_text( columns = temp23 rows = rows ).
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.
  METHOD print_set.
    DATA temp25 TYPE zabapdoc_cl_adoc_pdf=>ty_sources.
    CLEAR temp25.
    DATA temp26 LIKE LINE OF temp25.
    temp26-content = files-pdf.
    INSERT temp26 INTO TABLE temp25.
    temp26-content = packing_slip( files-invoice ).
    INSERT temp26 INTO TABLE temp25.
    result = zabapdoc_cl_adoc_pdf=>assemble( sources = temp25 stamp = stamp ).
  ENDMETHOD.

  METHOD successor.
    IF number IS INITIAL OR source-number IS INITIAL OR number = source-number. RETURN. ENDIF.
    CASE source-kind.
      WHEN 'QUOTE'. IF kind <> 'ORDER'. RETURN. ENDIF.
      WHEN 'ORDER' OR 'PURCHASE'. IF kind <> 'DELIVERY' AND kind <> 'PROFORMA' AND kind <> 'INVOICE'. RETURN. ENDIF.
      WHEN 'DELIVERY'. IF kind <> 'INVOICE' AND kind <> 'RETURN'. RETURN. ENDIF.
      WHEN 'PROFORMA'. IF kind <> 'INVOICE'. RETURN. ENDIF.
      WHEN 'INVOICE'. IF kind <> 'CREDIT' AND kind <> 'REMINDER'. RETURN. ENDIF.
      WHEN 'REMINDER'. IF kind <> 'DUNNING'. RETURN. ENDIF.
      WHEN OTHERS. RETURN.
    ENDCASE.
    result = source.
    result-kind = kind.
    result-reference = source-number.
    CASE source-kind.
      WHEN 'ORDER'. result-sales_order = source-number.
      WHEN 'PURCHASE'. result-buyer_order = source-number.
      WHEN 'DELIVERY'. result-shipment = source-number.
      WHEN 'INVOICE'. DATA temp27 TYPE zabapdoc_cl_adoc_einv=>ty_s_preceding.
                      CLEAR temp27.
                      temp27-number = source-number.
                      APPEND temp27 TO result-preceding.
    ENDCASE.
    result-number = number.
    result-payment-remittance = number.
  ENDMETHOD.


  METHOD price_for.
    IF quantity <= 0 OR discount < 0 OR discount > 100. RETURN. ENDIF.
    DATA tier LIKE LINE OF tiers.
    LOOP AT tiers INTO tier.
      IF tier-minimum > quantity. EXIT. ENDIF.
      IF tier-price < 0 OR tier-minimum < 0. CLEAR price. RETURN. ENDIF.
      price = tier-price * ( 100 - discount ) / 100.
    ENDLOOP.
  ENDMETHOD.

  METHOD remaining.
    DATA work LIKE source.
    work = source.
    DATA ids TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    FIELD-SYMBOLS <line> LIKE LINE OF work-items.
    LOOP AT work-items ASSIGNING <line>.
      IF <line>-id IS INITIAL OR <line>-quantity <= 0. RETURN. ENDIF.
      INSERT <line>-id INTO TABLE ids.
      IF sy-subrc <> 0. RETURN. ENDIF.
    ENDLOOP.
    DATA part LIKE LINE OF shipped.
    LOOP AT shipped INTO part.
      READ TABLE work-items ASSIGNING <line> WITH KEY id = part-id.
      IF sy-subrc <> 0. RETURN. ENDIF.
      IF part-unit <> <line>-unit OR part-quantity <= 0 OR part-quantity > <line>-quantity. RETURN. ENDIF.
      <line>-quantity = <line>-quantity - part-quantity.
      CLEAR <line>-net_amount.
    ENDLOOP.
    DELETE work-items WHERE quantity = 0.
    result = work.
  ENDMETHOD.

  METHOD settle.
    IF total < 0 OR paid < 0 OR credited < 0. RETURN. ENDIF.
    balance-valid = abap_true.
    balance-outstanding = total - paid - credited.
    IF balance-outstanding < 0.
      balance-credit = 0 - balance-outstanding.
      CLEAR balance-outstanding.
    ENDIF.
  ENDMETHOD.


ENDCLASS.
