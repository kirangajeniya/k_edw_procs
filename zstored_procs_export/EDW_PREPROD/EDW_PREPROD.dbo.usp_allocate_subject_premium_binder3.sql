-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_allocate_subject_premium_binder3


CREATE PROCEDURE dbo.usp_allocate_subject_premium_binder3
	@Period VARCHAR(10)
AS 

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @v_log_message VARCHAR(4000) ,
        @v_trx_being_processed varchar(255) ,
        @vdtPeriodDate AS DATETIME ,
        @vdtLastDateofMonth AS DATETIME ,
        @v_accounting_period VARCHAR(8) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
				
		IF isdate(@Period) = 0 
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied is not a valid date: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		SET @vdtPeriodDate = @Period
		SET @vdtLastDateofMonth = DateAdd(Month, 1, @vdtPeriodDate - Day(@vdtPeriodDate) + 1) -1

		IF @vdtPeriodDate <> @vdtLastDateofMonth
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied must be the last date of the month: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		set @v_accounting_period = convert(varchar(4),year(@vdtPeriodDate)) + '/' + case when month(@vdtPeriodDate) < 10 then '0' else '' end + convert(varchar(2),month(@vdtPeriodDate))
		
		/******************************************************************************************************************
		Declare cursor to get the transactions to allocate binders
		*******************************************************************************************************************/


		DECLARE @BINDER_MSTR_PLCY_NBR AS VARCHAR(75) ,
		    @CHILD_PLCY_NBR AS VARCHAR(75) ,
		    @OriginalCurrencyCode AS VARCHAR(255) ,
		    @TXN_PROD_DEPT_CD AS VARCHAR(10) ,
		    @TRANSACTION_LINE_OF_BUSIN AS VARCHAR(10) ,
		    @TREATY_ID AS INT ,
		    @AcctPremUSD as money ,
		    @v_layer1_premium_usd money ,
		    @v_layer2_premium_usd money ,
		    @v_layer3_premium_usd money ,
		    @v_layer4_premium_usd money ,
		    @AcctPremOrig as money ,
		    @v_layer1_premium_orig money ,
		    @v_layer2_premium_orig money ,
		    @v_layer3_premium_orig money ,
		    @v_layer4_premium_orig money ,
		    @AUDIT_NBR AS VARCHAR(255) ,
		    @STATSHEADERSEQ AS VARCHAR(255) ,
		    @StatsSecSeq AS VARCHAR(255) ,
		    @StatsAmtSeq AS VARCHAR(255) ,
		    @StatsPostingSeq AS VARCHAR(255) ,
		    @StatsLedgerSeq AS VARCHAR(255) ,
		    @RSDUAcctPremOrig as money 

		DECLARE reins_trx_cursor CURSOR
		FOR
			SELECT [BINDER_MSTR_PLCY_NBR]
				  ,[CHILD_MSTR_PLCY_NBR]
				  ,[OriginalCurrencyCode]
				  ,[TXN_PROD_DEPT_CD]
				  ,[TRANSACTION_LINE_OF_BUSIN]
				  ,[treaty_id]
				  ,sum([transaction_prm_usd]) as [transaction_prm_usd]
				  ,sum([layer1_prm_usd]) as [layer1_prm_usd]
				  ,sum([layer2_prm_usd]) as [layer2_prm_usd]
				  ,sum([layer3_prm_usd]) as [layer3_prm_usd]
				  ,sum([layer4_prm_usd]) as [layer4_prm_usd]
				  ,sum([transaction_prm_orig]) as [transaction_prm_orig]
				  ,sum([layer1_prm_orig]) as [layer1_prm_orig]
				  ,sum([layer2_prm_orig]) as [layer2_prm_orig]
				  ,sum([layer3_prm_orig]) as [layer3_prm_orig]
				  ,sum([layer4_prm_orig]) as [layer4_prm_orig]
			  FROM [EDW_PREPROD].[dbo].[LOOKUP_TREATY_ALLOCATED_PREMIUM_BINDER]
			  GROUP BY [BINDER_MSTR_PLCY_NBR]
				  ,[CHILD_MSTR_PLCY_NBR]
				  ,[OriginalCurrencyCode]
				  ,[TXN_PROD_DEPT_CD]
				  ,[TRANSACTION_LINE_OF_BUSIN]
				  ,[treaty_id]
				  ,[automated_yn]
				  ,[fac_indicator_yn]
			  order by 1,2,3,4,5
			  
		OPEN reins_trx_cursor

    ALLOCATELOOP:

		FETCH NEXT FROM reins_trx_cursor INTO @BINDER_MSTR_PLCY_NBR, @CHILD_PLCY_NBR, @OriginalCurrencyCode, @TXN_PROD_DEPT_CD,
                                              @TRANSACTION_LINE_OF_BUSIN, @treaty_id, @AcctPremUSD, @v_layer1_premium_usd,
											  @v_layer2_premium_usd, @v_layer3_premium_usd, @v_layer4_premium_usd,
											  @AcctPremOrig, @v_layer1_premium_orig, @v_layer2_premium_orig,
                                              @v_layer3_premium_orig, @v_layer4_premium_orig
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEFINISH
        
		SET @v_trx_being_processed = @BINDER_MSTR_PLCY_NBR + '-' + @CHILD_PLCY_NBR
        
		SET @RSDUAcctPremOrig = 0

        select  top 1

			@AUDIT_NBR = rs.AUDIT_NBR,
			@STATSHEADERSEQ = rs.STATSHEADERSEQ,
			@StatsSecSeq = rs.StatsSecSeq,
			@StatsAmtSeq = rs.StatsAmtSeq,
			@StatsPostingSeq = rs.StatsPostingSeq,
			@StatsLedgerSeq = rs.StatsLedgerSeq,
			@RSDUAcctPremOrig = rs.premium

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON RS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON RS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999'
        WHERE   mpd.PLCY_NBR = @CHILD_PLCY_NBR and rs.premium <> 0 and 
		        MAP_ORIG_CURRENCY.ORIG_CURR_CD = @OriginalCurrencyCode and MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN = @TRANSACTION_LINE_OF_BUSIN and
				rs.TXN_PROD_DEPT_CD = @TXN_PROD_DEPT_CD and MT_AP.MONTH_CODE < replace(@v_accounting_period,'/','M')
		order by rs.premium desc

		if @RSDUAcctPremOrig = 0
		BEGIN
			SET @v_log_message = 'Unable to locate transaction to attach allocation'
			GOTO ALLOCATEWRITELOG
		END
		
		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			(AUDIT_NBR,STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq,StatsLedgerSeq,AccountingPeriod,treaty_id,
			 automated_yn,fac_indicator_yn,fac_prm_usd,transaction_prm_usd,layer1_prm_usd,layer2_prm_usd,layer3_prm_usd,layer4_prm_usd,
			 OriginalCurrencyCode,fac_prm_orig,transaction_prm_orig,layer1_prm_orig,layer2_prm_orig,layer3_prm_orig,layer4_prm_orig,insert_datetime)
			VALUES (@AUDIT_NBR,@STATSHEADERSEQ,@StatsSecSeq,@StatsAmtSeq,@StatsPostingSeq,@StatsLedgerSeq,@v_accounting_period,@treaty_id,
					'Y','N',0,@AcctPremUSD,@v_layer1_premium_usd,@v_layer2_premium_usd,@v_layer3_premium_usd,@v_layer4_premium_usd,
					@OriginalCurrencyCode,0,@AcctPremOrig,@v_layer1_premium_orig,@v_layer2_premium_orig,@v_layer3_premium_orig,
					@v_layer4_premium_orig,getdate()) 

		GOTO ALLOCATELOOP

    ALLOCATEWRITELOG:

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG
			(time_stamp,procedure_name,transaction_id,error_message)
			VALUES (getdate(),@v_process_name,@v_trx_being_processed,@v_log_message) 
		
		GOTO ALLOCATELOOP

    ALLOCATEFINISH:

		CLOSE reins_trx_cursor
		DEALLOCATE reins_trx_cursor
           
    ENDPROC:

			/*Gather info for etl_controller*/
			
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

