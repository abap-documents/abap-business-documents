CLASS zabapdoc_cl_adoc_business DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.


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
    CLASS-METHODS packing_slip IMPORTING invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      RETURNING VALUE(result) TYPE xstring.
    "! Assemble a printable bundle of summary and packing slip.
    CLASS-METHODS print_set IMPORTING files TYPE ty_set stamp TYPE string OPTIONAL RETURNING VALUE(result) TYPE xstring.
    CLASS-METHODS render IMPORTING invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      RETURNING VALUE(result) TYPE ty_set.
ENDCLASS.

CLASS zabapdoc_cl_adoc_business IMPLEMENTATION.
  METHOD render.
    DATA model TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    model = zabapdoc_cl_adoc_einv=>calculate( invoice ).
    result-invoice = model.
    result-xml = zabapdoc_cl_adoc_einv=>write( invoice = model profile = zabapdoc_cl_adoc_einv=>profiles-xrechnung ).
    DATA title TYPE string.
    title = |{ model-number } / { model-buyer-name }|.
    DATA total TYPE string.
    total = |{ model-totals-due DECIMALS = 2 NUMBER = RAW } { model-currency }|.
    DATA pdf TYPE REF TO zabapdoc_cl_adoc_pdf.
    pdf = zabapdoc_cl_adoc_pdf=>create( ).
    DATA layout TYPE REF TO zabapdoc_cl_adoc_pdf_layout.
    CREATE OBJECT layout TYPE zabapdoc_cl_adoc_pdf_layout EXPORTING PDF = pdf.
    layout->set_font( font = pdf->font( ) size = 11 ).
    layout->text( `Order summary` )->text( title ).
    DATA doc TYPE REF TO zabapdoc_cl_adoc_docx_doc.
    doc = zabapdoc_cl_adoc_docx=>create( ).
    doc->heading( `Order confirmation` ).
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
      DATA temp3 TYPE zabapdoc_cl_adoc_html=>ty_s_row.
      CLEAR temp3.
      temp3-label = item-name.
      temp3-value = amount.
      INSERT temp3 INTO TABLE rows.
      DATA temp4 TYPE ty_point.
      CLEAR temp4.
      temp4-category = item-id.
      temp4-amount = item-net_amount.
      INSERT temp4 INTO TABLE points.
    ENDLOOP.
    DATA temp5 TYPE zabapdoc_cl_adoc_chart=>ty_s_config.
    CLEAR temp5.
    temp5-title = |Net by line / { model-currency }|.
    temp5-type = `BAR`.
    temp5-category = `CATEGORY`.
    DATA temp1 TYPE zabapdoc_cl_adoc_chart=>ty_t_series.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-field = `AMOUNT`.
    temp2-label = `Net`.
    temp2-color = `#176657`.
    INSERT temp2 INTO TABLE temp1.
    temp5-t_series = temp1.
    result-svg = zabapdoc_cl_adoc_chart=>svg( data = points config = temp5 ).
    DATA due TYPE string.
    due = |Amount due { total }|.
    layout->text( due ).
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
    layout->text( `Packing slip` )->text( |{ invoice-number } / { invoice-buyer-name }| ).
    DATA rows TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_text_row.
    DATA item LIKE LINE OF invoice-t_line.
    LOOP AT invoice-t_line INTO item.
      DATA temp6 TYPE string_table.
      CLEAR temp6.
      INSERT item-id INTO TABLE temp6.
      INSERT item-name INTO TABLE temp6.
      DATA temp3 LIKE LINE OF temp6.
      temp3 = |{ item-quantity STYLE = SIMPLE } { item-unit }|.
      INSERT temp3 INTO TABLE temp6.
      INSERT temp6 INTO TABLE rows.
    ENDLOOP.
    DATA temp8 TYPE zabapdoc_cl_adoc_pdf_layout=>ty_t_column.
    CLEAR temp8.
    DATA temp9 LIKE LINE OF temp8.
    temp9-title = `ID`.
    INSERT temp9 INTO TABLE temp8.
    temp9-title = `Item`.
    INSERT temp9 INTO TABLE temp8.
    temp9-title = `Quantity`.
    INSERT temp9 INTO TABLE temp8.
    layout->table_text( columns = temp8 rows = rows ).
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.
  METHOD print_set.
    DATA temp10 TYPE zabapdoc_cl_adoc_pdf=>ty_sources.
    CLEAR temp10.
    DATA temp11 LIKE LINE OF temp10.
    temp11-content = files-pdf.
    INSERT temp11 INTO TABLE temp10.
    temp11-content = packing_slip( files-invoice ).
    INSERT temp11 INTO TABLE temp10.
    result = zabapdoc_cl_adoc_pdf=>assemble( sources = temp10 stamp = stamp ).
  ENDMETHOD.
ENDCLASS.
