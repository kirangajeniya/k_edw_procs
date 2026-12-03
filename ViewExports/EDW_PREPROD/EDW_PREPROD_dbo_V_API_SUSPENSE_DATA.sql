
/* 8.2.2033 */
CREATE VIEW dbo.V_API_SUSPENSE_DATA 
(BATCH_ID, 
 BATCH_NAME, 
 IMPORT_FILE_DEFINITION_NAME, 
 REASON_TEXT, 
 FIELD_NAME, 
 ERROR_VALUE, 
 FILE_ROW, 
 FIELD_NR, 
 REASON_CODE, 
 SOURCE_LINE, 
 HEADER_LINE) 
AS 
SELECT 
           te.batch_id, 
           tb.batch_name, 
           tb.ifd_name import_file_definition_name, 
           case reason 
                when 0 then 'Invalid reason' 
                when 1 then 'BE not found' 
                when 2 then 'Failed to create BE' 
                when 3 then 'BE code field blank' 
                when 4 then 'Missing measure' 
                when 5 then 'Invalid measure' 
                when 6 then 'Unit of measure blank' 
                when 7 then 'Unit of measure not found' 
                when 8 then 'Missing multiplier' 
                when 9 then 'Invalid date' 
                when 10 then 'BE name blank for new BE' 
                when 11 then 'Invalid type' 
                when 12 then 'Invalid multiplier' 
                when 13 then 'Invalid attribute' 
                when 14 then 'Transaction reference blank' 
                when 15 then 'Duplicate transaction reference' 
                when 16 then 'BE name blank' 
                when 17 then 'Duplicate BE Name' 
                when 18 then 'BE Compound not found' 
                when 19 then 'Invalid BE name' 
                when 20 then 'Other BE field failure' 
                when 21 then 'Additional BE code field blank' 
                when 22 then 'Invalid BE naming scheme' 
                when 23 then 'BE attribute blank' 
                when 24 then 'BE invalid attribute' 
                when 25 then 'BE Missing parent' 
                when 26 then 'BE naming scheme blank' 
                when 27 then 'BE Code blank' 
                when 28 then 'BE Code not found' 
                when 29 then 'Date lookup date blank' 
                when 30 then 'Date lookup date not found' 
                when 31 then 'Transaction date conversion failed' 
                when 32 then 'Invalid transaction date format' 
                when 33 then 'Elapsed time date format invalid (date 1)' 
                when 34 then 'Elapsed time date format invalid (date 2)' 
                when 35 then 'Multiplier operand 1 invalid' 
                when 36 then 'Multiplier operand 2 invalid' 
                when 37 then 'Invalid range' 
                when 38 then 'Not in range' 
                when 39 then 'Split index out of range' 
                when 40 then 'Split column index out of range' 
                when 41 then 'Split - no return value' 
                when 42 then 'Supplied unit of measure empty' 
                when 43 then 'Supplied unit of measure not found' 
                when 44 then 'Supplied unit of measure invalid' 
                else 'Unknown reason' 
        end reason_text, 
        SUBSTRING( 
                th.input_record, 
                case 
                        te.field_nr 
                        when 1 
                        then 1 
                        else dbo.INSTR(th.input_record,',',1,te.field_nr-1) + 1 
                end, 
                case 
                        dbo.INSTR(th.input_record,',',1,te.field_nr) 
                        when 0 
                        then LEN(th.input_record) + 1 
                        else dbo.INSTR(th.input_record,',',1,te.field_nr) 
                end 
                - case 
                        te.field_nr 
                        when 1 
                        then 1 
                        else dbo.instr(th.input_record,',',1,te.field_nr-1) + 1 
                end ) field_name, 
           te.[key] error_value, 
           te.record_ord file_row, 
           te.field_nr, 
           te.reason reason_code, 
           ts.input_record source_line, 
           th.input_record header_line 
FROM 
        transactionexception te 
	  inner join transactionsuspense ts 
	  on te.batch_id = ts.batch_id 
	  and te.record_ord = ts.record_ord 
        inner join v_api_transaction_batches tb 
	  on  te.BATCH_ID = tb.batch_id 
        inner join 
		(select batch_id,input_record 
		 from   transactionsuspense 
		 where  record_ord = 4000000000) th 
	  on te.batch_id = th.batch_id

