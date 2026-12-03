-- Database: Accounting
-- Schema: AT
-- Procedure: GENERATE_ETL_SPROC_AT

 
    
 CREATE PROCEDURE [AT].[GENERATE_ETL_SPROC_AT] @P_PROCESS_ID INT
AS
    DECLARE @v_proc_text   VARCHAR(MAX),
            @v_proc_text2  VARCHAR(MAX),
            @v_sproc_name  VARCHAR(128),
            @v_Select      VARCHAR(MAX),
            @v_From        VARCHAR(max),
            @v_Whare       VARCHAR(max),
            @v_Params      VARCHAR(8000),
            @CRLF          CHAR(2),
            @TAB           CHAR(1),
            @v_source_name VARCHAR(128),
            @v_table_name  VARCHAR(128),
            @v_touch       CHAR(1),
            @p_execute     INT          = 1,
            @v_qry_text    VARCHAR(8000);

    SET @TAB = CHAR(9);
    SET @CRLF = CHAR(13) + CHAR(10);


    SELECT @v_sproc_name = Process_Name,
           @v_Select = ISNULL(Select_C, ''),
           @v_From = ISNULL(From_C, ''),
           @v_Whare = ISNULL(Whare_C, ''),
           @v_Params = ISNULL(Params, '')
       FROM    at.AccountingTreatmentbasis
     WHERE ID = @p_Process_ID;
    SET @v_sproc_name = 'usp_getat_' + @v_sproc_name;
	   
	   SET @v_proc_text ='' 
    SET @v_proc_text = @v_proc_text + 'IF EXISTS(SELECT * FROM sysobjects WHERE name = ''' +   @v_sproc_name + ''')' + @CRLF;
 
    SET @v_proc_text = @v_proc_text + @TAB + 'DROP PROC ' + 'at' + '.' + @v_sproc_name + @CRLF
  
    IF @p_execute = 0
        SET @v_proc_text = @v_proc_text + 'GO' + @CRLF;

    SET @v_proc_text = @v_proc_text + @CRLF;
	
    IF @p_execute = 1
    BEGIN
        EXEC (@v_proc_text);
        SET @v_proc_text = '';
    END;

    SET @v_proc_text = '';
	SET @v_proc_text2 =''
    SET @v_proc_text = @v_proc_text + 'CREATE PROC ' + 'at' + '.' + @v_sproc_name + '  ' + @v_Params + @CRLF;
    SET @v_proc_text
        = @v_proc_text + @CRLF + '----------------------------------------------------------------------------' + @CRLF;
    SET @v_proc_text = @v_proc_text + '-- Author: ' + @TAB + @TAB + @TAB + 'N Reilly' + @CRLF;
    SET @v_proc_text = @v_proc_text + '-- Date: ' + @TAB + @TAB + CAST(GETDATE() AS CHAR(12)) + @CRLF;
    SET @v_proc_text = @v_proc_text + '-- Description: ' + @TAB + @v_sproc_name + +@v_sproc_name + @CRLF;
    SET @v_proc_text = @v_proc_text + '-- Revision: ' + @CRLF;
    SET @v_proc_text
        = @v_proc_text + '----------------------------------------------------------------------------''' + @CRLF
          + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'AS' + @CRLF;

    SET @v_proc_text = @v_proc_text + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'SET NOCOUNT ON' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'SET XACT_ABORT ON' + @CRLF;
    SET @v_proc_text = @v_proc_text + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_source_name VARCHAR(75) , -- source of data' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_last_processed_audit_key BIGINT ,' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_max_audit_key BIGINT ,' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_max_external_event_id BIGINT,' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_checkpoint BIGINT ,' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_process_start_datetime DATETIME , -- run start time' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_process_end_datetime DATETIME , -- run end time' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_rows_processed BIGINT , -- rows inserted' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_data_datetime DATETIME , -- data processed up to' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_user_message VARCHAR(8000) ,' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_error INT ,' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_error_severity INT ,' + @CRLF;
	SET @v_proc_text = @v_proc_text + @TAB + '@Period datetime = at.get_accounting_period(),' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_error_state INT, ' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@qry varchar(MAX), ' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_from VARCHAR(21), ' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '@v_to VARCHAR(21) ' + @CRLF;
    SET @v_proc_text = @v_proc_text + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'SET @v_error = 0' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + ''.''        + OBJECT_NAME(@@PROCID)' + @CRLF;
    SET @v_proc_text = @v_proc_text + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'SET @v_rows_processed = 0' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'SET @v_process_start_datetime = CURRENT_TIMESTAMP' + @CRLF;
    SET @v_proc_text = @v_proc_text + @CRLF;
	
    SET @v_proc_text = @v_proc_text + @TAB + 'SELECT  @v_data_datetime = data_datetime,' + @CRLF;
    --SET @v_proc_text = @v_proc_text + @TAB +    '   @v_from = data_datetime,' + @CRLF          

    --SET @v_proc_text = @v_proc_text + @TAB +    'SET ' + @CRLF      
    SET @v_proc_text = @v_proc_text + @TAB + '   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + '   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'FROM    etl.dbo.etl_controller' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'WHERE   process_name = @v_process_name' + @CRLF;
    SET @v_proc_text = @v_proc_text + @CRLF;
    SET @v_proc_text = @v_proc_text + 'BEGIN TRY' + @CRLF;
    SET @v_proc_text = @v_proc_text + @TAB + 'BEGIN TRANSACTION' + @CRLF;
    SET @v_proc_text = @v_proc_text + @CRLF;
	
    SET @v_proc_text  = @v_proc_text
          + ' INSERT INTO at.SubLedger_Details
              ( AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                Amount ,
                DebitCredit ,
                ConversionCode ,
                ConversionRate ,
                OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                Description ,
                LegalEntity ,
                L_01 ,
                L_02 ,
                L_03 ,
                L_04 ,
                L_05 ,
                L_06 ,
                L_07 ,
                L_08 ,
                L_09 ,
                L_10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                --DueDate ,
                DateAdded ,
               -- CATA_LOB ,
                SourceSystem ,
                Policy_Number ,
               -- PaymentMethod ,
                ICPPercentage ,
                CommissionICPPercent ,
                FETICPPercent ,
                ReportingAmount_3 ,
                ReportingAmount_4 ,
                GeneralDesc ,			   
                AUDIT_NBR ,
                AT_RECON_ID ,
                GD9,GD8,GD7
              )
      
	   SELECT  AccountingTreatmentID ,
                Period ,
                AccountCode ,
                TransactionDate ,
                
                 SUM(sub.amount)
                  AS Amount , '

				  IF  @v_sproc_name  in ('usp_getat_ceded_uepr','usp_getat_UEPR' ) 
				  BEGIN
				 SET @v_proc_text  = @v_proc_text  + 'sub.DEBITCREDIT as DebitCredit ,'
				 END
				   ELSE 
				   BEGIN
                  SET @v_proc_text  = @v_proc_text  + 'CASE
           WHEN SUM(sub.Amount) > 0 THEN
               ''D''
           WHEN SUM(sub.Amount) = 0 THEN
               CASE
                   WHEN SUM(sub.OtherAmount) > 0 THEN
                       ''D''
                   WHEN SUM(sub.OtherAmount) = 0 THEN
                       CASE
                           WHEN SUM(ReportingAmount_3) > 0 THEN
                               ''D''
                           WHEN SUM(ISNULL(ReportingAmount_3, 0)) = 0 THEN
                               CASE
                                   WHEN SUM(ISNULL(ReportingAmount_4, 0)) > 0 THEN
                                       ''D''
                                   ELSE
                                       ''C''
                               END
                           ELSE
                               ''C''
                       END
                   ELSE
                       ''C''
               END
           ELSE
               ''C''
       END AS DebitCredit ,'
					 END
               SET @v_proc_text  = @v_proc_text  + '  ConversionCode AS ConversionCode ,
                NULL AS ConversionRate ,
                 
                 SUM(sub.OTHERAMOUNT)
                   AS OtherAmount ,
                JournalType ,
                JournalSource ,
                TransactionReference ,
                [DESCRIPTION] ,
                LegalEntity ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                SubjectToPooling ,
                SubjectToICP ,
                SubjectToICPAssumption ,
                sub.dateadded ,
                SourceSystem ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,
                                 
                SUM(isnull( sub.ReportingAmount_3 ,0))				
                 AS ReportingAmount_3 ,
				 
                SUM(isnull( sub.ReportingAmount_4,0))   AS 	 ReportingAmount_4  ,
                GeneralDesc ,               
                sub.AUDIT_NBR ,
                CAST(sub.AccountingTreatmentID AS VARCHAR(26)) + ''_'' 
				+ CAST(DENSE_RANK() OVER ( ORDER BY AccountingTreatmentID , Period ,  TransactionReference , TransactionDate , ConversionCode , ConversionRate , JournalType , JournalSource , [DESCRIPTION] , LegalEntity , SubjectToPooling , SubjectToICP , SourceSystem , sub.L01 , L02 , L03 , L04 , L05 , L06 , L07 , L08 , L09 , L10 , GeneralDesc, sub.GD9 ,sub.GD8,
							--- sub.AUDIT_NBR,  should exclude the audit number always to get the reconid
                        sub.dateadded, sub.TRANSACTIONICP, sub.CommissionICP, sub.FetICP,  SubjectToICPAssumption,sub.DebitCredit ) AS VARCHAR(25))
                + ''_'' + sub.LegalEntity + ''_'' + right(sub.Period,2) AT_RECON_ID, sub.GD9,sub.GD8,sub.GD7
        FROM    ('            + @CRLF;
		 

   -- SET @v_proc_text = @v_proc_text + @v_Select + @CRLF
	
    SET @v_proc_text2 = @v_proc_text2 + @v_From + @CRLF;

    SET @v_proc_text2 = @v_proc_text2 + @v_Whare + @CRLF;
 
	SET @v_proc_text2 = @v_proc_text2 + '   ) AS sub 
        GROUP BY AccountingTreatmentID ,
                Period ,
                AccountCode,
                TransactionReference ,
                TransactionDate ,
                DebitCredit , 
                ConversionCode ,
                ConversionRate ,
                JournalType ,
                JournalSource ,
                [DESCRIPTION] ,
                LegalEntity ,
                SubjectToPooling ,
                SubjectToICP ,
                SourceSystem ,
                sub.L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                GeneralDesc ,
                sub.GD9 ,
                sub.AUDIT_NBR ,
                sub.PLCY_NBR ,
                sub.TRANSACTIONICP ,
                sub.CommissionICP ,
                sub.FetICP ,                
                sub.ContraCreditDebit ,
                SubjectToICPAssumption,
				 sub.dateadded, sub.GD8,sub.GD7  '
				 
				  IF ( @v_sproc_name NOT LIKE '%ibnr%')  
				  Begin
				IF  @v_sproc_name NOT IN ('usp_getat_ceded_uepr','usp_getat_UEPR','usp_getat_DAC','usp_getat_ceded_comm_dac')

				  
				  	BEGIN
                  SET @v_proc_text2 = @v_proc_text2 + 'HAVING  SUM(sub.Amount) <> 0;' + @CRLF; 
					 END
        END
	
    --SET @v_proc_text = @v_proc_text + @TAB +  '/*Collect values for the etl_contoller:*/' + @CRLF            
    SET @v_proc_text2 =  @v_proc_text2  + @TAB + 'SET @v_rows_processed = ROWCOUNT_BIG()' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + 'SET @v_last_processed_audit_key = SCOPE_IDENTITY()' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + 'SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @CRLF;
    ---SET @v_proc_text2 = @v_proc_text2 + @TAB +  '/*Log the process to the etl_controller table:*/' + @CRLF            
    SET @v_proc_text2 = @v_proc_text2 + @TAB + 'SET @v_process_end_datetime = CURRENT_TIMESTAMP' + @CRLF;
    --SET @v_proc_text2 = @v_proc_text2 + @TAB +        'SELECT @v_data_datetime = MAX(tmstmp) FROM ' + @CRLF           
    SET @v_proc_text2 = @v_proc_text2 + @CRLF;
    SET @v_proc_text2  = @v_proc_text2 + @TAB + 'EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pn_rows_processed = @v_rows_processed,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pn_max_external_event_id = @v_max_external_event_id,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pdt_data_datetime = @v_data_datetime,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pdt_process_start_datetime = @v_process_start_datetime,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pdt_process_end_datetime = @v_process_end_datetime,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pn_error_number = @v_error, @ps_comment = NULL,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + '@pn_max_processed_event_id = @v_max_audit_key, ' + @CRLF;
	SET @v_proc_text2 = @v_proc_text2 + @TAB + '@ps_parameter=@SrcSystem' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'COMMIT TRANSACTION' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + 'END TRY' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + 'BEGIN CATCH' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'IF @@TRANCOUNT > 0' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'ROLLBACK TRANSACTION ;' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @CRLF;
    ---SET @v_proc_text2 = @v_proc_text2 + @TAB + '/*Log the process to the etl_controller table:*/' + @CRLF            
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'SET @v_process_end_datetime = CURRENT_TIMESTAMP' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'SET @v_error = ERROR_NUMBER()' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'SET @v_error_severity = ERROR_SEVERITY() ;' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'SET @v_error_state = ERROR_STATE() ;' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + 'SET @v_user_message = ''Error: Loading ''  + @v_process_name' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '+ '' data between event range ''' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '+ ISNULL(CAST(@v_from AS VARCHAR), ''NULL'') + '' and ''' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '+ ISNULL(CAST(@v_to AS VARCHAR), ''NULL'') + '' .''' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @CRLF;
    SET @v_proc_text2= @v_proc_text2 + @TAB + 'EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pn_rows_processed = @v_rows_processed,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pdt_process_start_datetime = @v_process_start_datetime,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pdt_data_datetime = @v_data_datetime,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pdt_process_end_datetime = @v_process_end_datetime,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pn_error_number = @v_error, @ps_comment = @v_user_message,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + '@pn_max_processed_event_id = @v_max_audit_key,' + @CRLF;
	SET @v_proc_text2 = @v_proc_text2 + @TAB + '@ps_parameter=@SrcSystem' + @CRLF;

    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'EXEC etl.dbo.insert_error_log @process_name = @v_process_name,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + @TAB + '@user_message = @v_user_message, @status = 0,' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + @TAB + '@remedy = ''Contact DB-DW''' + @CRLF;

    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + @TAB + 'RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )' + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @CRLF;
    SET @v_proc_text2 = @v_proc_text2 + @TAB + 'END CATCH' + @CRLF;
	 
    IF @p_execute = 1
    BEGIN
        PRINT (@v_proc_text) 
		PRINT (@v_Select) 
		PRINT(@v_proc_text2) 
        EXEC (@v_proc_text + @v_Select +  @CRLF + @v_proc_text2);
    --EXEC etl.dbo.load_etl_controller_default @ps_source_name = @p_source_system,          
    --@ps_process_name = @v_sproc_name,           
    --@ps_source_table = @p_source_table_name,           
    --@ps_destination_table = @p_target_table_name,          
    --@ps_process_type = 'STAGE'          
    END;
    ELSE
       PRINT @v_proc_text;




