-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_TDS_Account_Allocation


CREATE PROCEDURE edw2.usp_load_TDS_Account_Allocation
	
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

		SELECT AuditNumber,
		CAST(CAST(TDS.StatsLedgerSeq AS VARCHAR(25))+'/'+ CAST(TDS.StatsPostingAmtSeq AS VARCHAR(10)) AS VARCHAR(35))  AS ExistingStatLedgerSeq
		INTO #ExistingStatLedgerSeq
		FROM EDW_STAGING.Genius.[TDS_Account_Allocation] STG
			 JOIN EDW_PREPROD.edw2.TDS_ACCOUNT_ALLOCATION TDS 
				ON STG.StatsLedgerSeq = TDS.StatsLedgerSeq AND STG.StatsPostingAmtSeq = TDS.StatsPostingAmtSeq

		DELETE FROM	EDW_PREPROD.edw2.TDS_Account_Allocation
		WHERE AuditNumber IN ( 
			SELECT AuditNumber FROM #ExistingStatLedgerSeq
		);
		--WHERE CAST(CAST(StatsLedgerSeq AS VARCHAR(25))+'/'+ CAST(StatsPostingAmtSeq AS VARCHAR(10)) AS VARCHAR(35)) IN (
		--	SELECT ExistingStatLedgerSeq FROM #ExistingStatLedgerSeq
		--)

		INSERT INTO EDW_PREPROD.edw2.TDS_Account_Allocation
		(
			   [TRANSACTION_DATE]
			  ,[TRANSACTION_REF]
			  ,[ALLOCATION_BALANCE_LEVEL]
			  ,[ALLOCATION_METHOD]
			  ,[ALLOCATION_SESSION_STATUS]
			  ,[ALLOCATION_SOURCE]
			  ,[ENTRY_USER]
			  ,[GROSS_RI]
			  ,[PAID_AMOUNT]
			  ,[SETTLEMENT_COMPANY]
			  ,[ENTRY_DATE_DAY]
			  ,[ORIG_ORIGINAL_CURRENCY]
			  ,[ALLOCATEDAMTORIG]
			  ,[ALLOCATEDAMTSETT]
			  ,[ALLOCATEDAMTUSD]
			  ,[OPENAMTORIG]
			  ,[OPENAMTSETT]
			  ,[OPENAMTUSD]
			  ,[SETTLEEXCDIFFUSD]
			  ,[SETTLEMENT_ORIGINAL_CURRE1]
			  ,[ALLOCATION_DAY]
			  ,[ACCOUNTING_PERIOD_MONTH]
			  ,[StatsLedgerSeq]
			  ,[StatsPostingAmtSeq]
			  ,[AllocationNumber]
			  ,[AllocationReversable]
			  ,[NARRATIVEGROUPCODE]
			  ,[ReversalAllocationNumber]
			  ,[AuditNumber]
			  ,[AccountToBaseRate]
			  ,[ACCOUNTTOBASEOPERATOR]
			  ,[ORIGINALTOBASERATE]
			  ,[ORIGINALTOBASEOPERATOR]
			  ,[SettlementToBaseRate]
			  ,[SettlementToBaseOperator]
			  ,[audit_number]
			  ,[INSERT_DATETIME]
		) 

				SELECT  										
					cast(SUBSTRING(KalidoTransactionDate,1,10) as DATETIME) AS TRANSACTION_DATE,
					CONVERT(varchar(255), newid())  AS TRANSACTION_REFERENCE,
					bal_lvl.OLD_BE_ID AS ALLOC_BAL_LEVEL_OID ,
					alloc_mthd.OLD_BE_ID AS ALLOC_MTHD_OID ,
					alloc_sess_sts.OLD_BE_ID AS ALLOC_SESS_STS_OID ,
					alloc_src.OLD_BE_ID AS ALLOC_SRC_OID ,
					ent_usr.OLD_BE_ID AS ENT_USR_OID ,
					gross_ri.OLD_BE_ID AS GROSS_RI_OID ,
					paid_amt.OLD_BE_ID AS PAID_AMT_OID ,
					SETT_COMP.OLD_BE_ID AS SETT_COMP_OID ,
					entry_date.DAY_ AS ENTRY_DATE_DAY__OID ,
					or_c.OLD_BE_ID AS ORIG_ORIG_CURR_OID ,
					K0.AllocAmtOrig AS ALLOC_AMT_ORIG ,
					K0.AllocAmtSett AS ALLOC_AMT_SETT ,
					K0.AllocAmtUSD AS ALLOC_AMT_USD ,
					K0.OPENAMTORIG AS OPEN_AMT_ORIG ,
					K0.OPENAMTSETT AS OPEN_AMT_SETT ,
					K0.OPENAMTUSD AS OPEN_AMT_USD,
					K0.SettXDiffAmtUSD AS SETTLE_EXC_DIFF_USD ,
					sett_or_c.OLD_BE_ID AS SETTLEMENT_ORIG_CURR_OID ,
					alloc_day.DAY_ AS ALLOCATION_DAY__OID ,
					acc_per_m.MONTH_ AS ACCNT_PERIOD_MONTH_OID ,
					K0.StatsLedgerSeq AS StatsLedgerSeq ,
					K0.StatsPostingAmtSeq AS StatsPostingAmtSeq ,
					K0.AllocNumber AS AllocationNumber ,
					K0.AllocReversible AS AllocationReversable ,
					K0.NarrativeGrp_CD AS NARRATIVEGROUPCODE ,
					K0.ReverseAllocNum AS ReversalAllocationNumber ,
					K0.AuditNum AS AuditNumber ,
					K0.AcctToBaseRate AS AccountToBaseRate ,
					K0.AcctToBaseOper AS ACCOUNTTOBASEOPERATOR ,
					K0.OrigToBaseRate AS ORIGINALTOBASERATE ,
					K0.OrigToBaseOper AS ORIGINALTOBASEOPERATOR ,
					K0.SettToBaseRate AS SettlementToBaseRate ,
					K0.SettToBaseOper AS SettlementToBaseOperator ,
					K0.AUDIT_NUMBER,
					getdate()
				FROM      EDW_STAGING.genius.TDS_ACCOUNT_ALLOCATION AS K0
				LEFT JOIN EDW_PREPROD.[cognos].[att_alloc_bal_level] bal_lvl ON K0.AllocBalLevel_CD = bal_lvl.alloc_bal_level_cd 
				AND bal_lvl.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD..MAP_TIME acc_per_m ON K0.AccountingPeriod COLLATE DATABASE_DEFAULT = acc_per_m.MONTH_CODE AND acc_per_m.DAY_ = '$NOOID'
				LEFT JOIN EDW_PREPROD..MAP_TIME alloc_day ON K0.AllocDate COLLATE DATABASE_DEFAULT = alloc_day.DAY_CODE
				LEFT JOIN EDW_PREPROD.[cognos].[att_alloc_mthd] alloc_mthd ON K0.AllocMethod_CD = alloc_mthd.alloc_mthd_cd 
				AND alloc_mthd.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.[cognos].[att_alloc_sess_sts] alloc_sess_sts ON K0.AllocSessSts_CD = alloc_sess_sts.alloc_sess_sts_cd 
				AND alloc_sess_sts.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.[cognos].[att_alloc_src] alloc_src ON K0.AllocSource_CD = alloc_src.alloc_src_cd 
				AND alloc_src.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.[cognos].[att_ent_usr] ent_usr ON K0.EntryUser_CD = ent_usr.ent_usr_cd 
				AND ent_usr.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD..MAP_TIME entry_date ON K0.EntryDate COLLATE DATABASE_DEFAULT = entry_date.DAY_CODE
				LEFT JOIN EDW_PREPROD.[cognos].[att_gross_ri] gross_ri ON K0.GrossRI_CD = gross_ri.gross_ri_cd 
				AND gross_ri.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.cognos.[att_orig_curr] or_c ON K0.OrigCurr_CD = or_c.orig_curr_cd  
				AND or_c.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.cognos.[att_paid_amt] paid_amt ON K0.PaidAmt_CD = paid_amt.paid_amt_cd  
				AND paid_amt.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.cognos.[ATT_SETT_COMP] SETT_COMP ON K0.SettComp_CD = SETT_COMP.SETT_COMP_CD  
				AND SETT_COMP.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN EDW_PREPROD.cognos.[att_orig_curr] sett_or_c ON K0.SettCurr_CD = sett_or_c.orig_curr_cd  
				AND sett_or_c.end_date = '9999-12-31 00:00:00.000'
			--WHERE CAST(CAST(K0.StatsLedgerSeq AS VARCHAR(25))+'/'+ CAST(K0.StatsPostingAmtSeq AS VARCHAR(10)) AS VARCHAR(35)) NOT IN (
			--	SELECT ExistingStatLedgerSeq FROM #ExistingStatLedgerSeq )
		
        DROP TABLE #ExistingStatLedgerSeq

        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

		ENDPROC:
			SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';
		
		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

