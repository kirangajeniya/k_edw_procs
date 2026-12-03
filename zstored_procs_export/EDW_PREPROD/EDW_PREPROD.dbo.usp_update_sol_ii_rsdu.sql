-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_sol_ii_rsdu


CREATE PROCEDURE dbo.usp_update_sol_ii_rsdu
AS /*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2024-05-10	Ben Renshaw		Added InceptionFrom and InceptionTo to the dbo.solvency_II_regulatory_etl table to allow Solvency II mapping by inception date
	**
	**
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	/*
	If data is valid and there is something to do... 
	*/

    BEGIN TRY 

        BEGIN TRANSACTION 
		
        DECLARE @v_summary_data_found INT = 0 ,
        @v_start_period VARCHAR(8) = '1900/01'

	--Code uncoded solvency_II_regulatory_key transactions in rs_direct_underwriting

	DECLARE @vdt_partition_date DATETIME
            SELECT  @vdt_partition_date = current_partition_date
            FROM    partition_manager
            WHERE   table_name = 'ALL'
				
        UPDATE  rs
        SET     TXN_PROD_DEPT_NM = pd.BE_NAME
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PROD_DEPT pd ON rs.TXN_PROD_DEPT_CD = pd.PLCY_PROD_DEPT_CD
                                                              AND pd.END_DATE = '12/31/9999'
        WHERE   rs.source_key = 1 AND rs.accounting_period_date >= @vdt_partition_date
							

        SELECT TOP 1
                @v_summary_data_found = 1
        FROM    AW_EDW.legacy.reins_summary_totals_acctg
        WHERE   policy_source = 'DRAGON'

        IF @v_summary_data_found = 1
            BEGIN
                SELECT  @v_start_period = MAX(accounting_period)
                FROM    AW_EDW.legacy.reins_summary_totals_acctg
                WHERE   policy_source = 'DRAGON'
                DELETE  FROM EDW_PREPROD.dbo.solvency_II_regulatory_rdu
                WHERE   AccountPeriod > @v_start_period
            END			

        TRUNCATE TABLE EDW_PREPROD.dbo.solvency_II_regulatory_rdu_tocode

        INSERT  INTO EDW_PREPROD.dbo.solvency_II_regulatory_rdu_tocode
                SELECT  rs.AUDIT_NBR ,
                        rs.STATSHEADERSEQ ,
                        rs.StatsSecSeq ,
                        rs.StatsAmtSeq ,
                        rs.StatsPostingSeq ,
                        rs.StatsLedgerSeq ,
                        rs.DIRECT_MSTR_PLCY_OID ,
                        rs.ACCOUNTING_PERIOD_MONTH__ ,
                        rs.TRANSACTION_INSURER_OID ,
                        rs.TXN_BRCH_OID ,
                        rs.TRANSACTION_LOB_OID ,
                        rs.TRANSACTION_ASLOB_OID ,
                        rs.TXN_PROD_DEPT_CD ,
                        rs.FINPRODGROUP ,
                        rs.DARWIN_TRX_ID ,
                        rs.COVERAGE
                FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                        LEFT OUTER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_rdu solII_rdu ON rs.AUDIT_NBR = solII_rdu.AUDIT_NBR
                                                              AND rs.STATSHEADERSEQ = solII_rdu.STATSHEADERSEQ
                                                              AND rs.StatsSecSeq = solII_rdu.StatsSecSeq
                                                              AND rs.StatsAmtSeq = solII_rdu.StatsAmtSeq
                                                              AND rs.StatsPostingSeq = solII_rdu.StatsPostingSeq
                WHERE   solII_rdu.AUDIT_NBR IS NULL
                        AND rs.TXN_PROD_DEPT_CD IS NOT NULL
						AND rs.accounting_period_date >= @vdt_partition_date

        INSERT  INTO EDW_PREPROD.dbo.solvency_II_regulatory_rdu
                ( AUDIT_NBR ,
                  STATSHEADERSEQ ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  StatsLedgerSeq ,
                  AccountPeriod ,
                  solvency_II_regulatory_key
                )
                SELECT  rs.AUDIT_NBR ,
                        rs.STATSHEADERSEQ ,
                        rs.StatsSecSeq ,
                        rs.StatsAmtSeq ,
                        rs.StatsPostingSeq ,
                        rs.StatsLedgerSeq ,
                        CAST(REPLACE(TIME_ACCOUNT_PERIOD.MONTH_CODE, 'M', '/') AS VARCHAR(8)) AS AccountPeriod ,
                        solII.solvency_II_regulatory_key
                FROM    EDW_PREPROD.dbo.solvency_II_regulatory_rdu_tocode rs
                        INNER JOIN SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC V_DARWIN_TRX ON rs.DARWIN_TRX_ID = V_DARWIN_TRX.DARWIN_TRX_ID COLLATE DATABASE_DEFAULT
                                                              AND rs.COVERAGE = V_DARWIN_TRX.COVERAGE COLLATE DATABASE_DEFAULT
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ON rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON pol.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD
                                                              AND ATT_PLCY.END_DATE = '12/31/9999'
                                                              AND ATT_PLCY.POLICY_SOURCE = 'DRAGON'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON rs.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID
                                                              AND TIME_ACCOUNT_PERIOD.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER TRX_INSURER ON rs.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID
                                                              AND TRX_INSURER.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON rs.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID
                                                              AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB MAP_TRANS_LOB ON rs.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID
                                                              AND MAP_TRANS_LOB.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB MP_TASLOB ON rs.TRANSACTION_ASLOB_OID = MP_TASLOB.BE_ID
                                                              AND MP_TASLOB.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII ON solII.source = ATT_PLCY.POLICY_SOURCE
                                                              AND ISNULL(solII.insurer_name,
                                                              'Uncoded') = ISNULL(TRX_INSURER.BE_NAME,
                                                              'Uncoded')
                                                              AND ISNULL(solII.branch_name,
                                                              'Uncoded') = ISNULL(MAP_TRX_BRCH.TXN_BRCH_NAME,
                                                              'Uncoded')
                                                              AND ISNULL(solII.product_group_name,
                                                              'Uncoded') = ISNULL(pol.PLCY_PROD_GRP_NAME,
                                                              'Uncoded')
                                                              AND solII.product_department_code = rs.TXN_PROD_DEPT_CD
                                                              AND ISNULL(solII.sub_product,
                                                              'Uncoded') = ISNULL(ATT_PLCY.POLICY_SUBPRODUCT,
                                                              'Uncoded')
                                                              AND ISNULL(solII.lob_code,
                                                              'Uncoded') = ISNULL(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN,
                                                              'Uncoded')
                                                              AND ISNULL(solII.actuarial_lob,
                                                              'Uncoded') = ISNULL(rs.FINPRODGROUP,
                                                              'Uncoded')
                                                              AND ISNULL(solII.US_business_type,
                                                              'Uncoded') = ISNULL(CASE
                                                              WHEN V_DARWIN_TRX.BUSINESSTYPECODE = 'B'
                                                              THEN 'Brokerage'
                                                              WHEN V_DARWIN_TRX.BUSINESSTYPECODE = 'S'
                                                              THEN 'Specialty'
                                                              ELSE ATT_PLCY.US_BUSINESS_TYPE
                                                              END, 'Uncoded')
                                                              AND ISNULL(solII.transaction_ASLOB_code,
                                                              'Uncoded') = ISNULL(MP_TASLOB.TRANSACTION_ASLOB_NAME,
                                                              'Uncoded')
                                                              AND ISNULL(solII.assumed_or_direct,
                                                              'Uncoded') = ISNULL(pol.ASSMD_DIRECT_NAME,
                                                              'Uncoded')
							AND COALESCE(solII.InceptionFrom, pol.INCEPT__1, '1 Jan 1900') <= COALESCE(pol.INCEPT__1, '1 Jan 1900')
							AND COALESCE(solII.InceptionTo, pol.INCEPT__1, '1 Jan 1900') >= COALESCE(pol.INCEPT__1, '1 Jan 1900')
        OPTION  ( FORCE ORDER )

        INSERT  INTO EDW_PREPROD.dbo.solvency_II_regulatory_rdu
                ( AUDIT_NBR ,
                  STATSHEADERSEQ ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  StatsLedgerSeq ,
                  AccountPeriod ,
                  solvency_II_regulatory_key
                )
                SELECT  rs.AUDIT_NBR ,
                        rs.STATSHEADERSEQ ,
                        rs.StatsSecSeq ,
                        rs.StatsAmtSeq ,
                        rs.StatsPostingSeq ,
                        rs.StatsLedgerSeq ,
                        CAST(REPLACE(TIME_ACCOUNT_PERIOD.MONTH_CODE, 'M', '/') AS VARCHAR(8)) AS AccountPeriod ,
                        solII.solvency_II_regulatory_key
                FROM    EDW_PREPROD.dbo.solvency_II_regulatory_rdu_tocode rs
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ON rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON pol.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD
                                                              AND ATT_PLCY.END_DATE = '12/31/9999'
                                                              AND ATT_PLCY.POLICY_SOURCE <> 'DRAGON'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON rs.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID
                                                              AND TIME_ACCOUNT_PERIOD.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER TRX_INSURER ON rs.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID
                                                              AND TRX_INSURER.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON rs.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID
                                                              AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB MAP_TRANS_LOB ON rs.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID
                                                              AND MAP_TRANS_LOB.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB MP_TASLOB ON rs.TRANSACTION_ASLOB_OID = MP_TASLOB.BE_ID
                                                              AND MP_TASLOB.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII ON solII.source = ATT_PLCY.POLICY_SOURCE
                                                              AND ISNULL(solII.insurer_name,
                                                              'Uncoded') = ISNULL(TRX_INSURER.BE_NAME,
                                                              'Uncoded')
                                                              AND ISNULL(solII.branch_name,
                                                              'Uncoded') = ISNULL(MAP_TRX_BRCH.TXN_BRCH_NAME,
                                                              'Uncoded')
                                                              AND ISNULL(solII.product_group_name,
                                                              'Uncoded') = ISNULL(pol.PLCY_PROD_GRP_NAME,
                                                              'Uncoded')
                                                              AND solII.product_department_code = rs.TXN_PROD_DEPT_CD
                                                              AND ISNULL(solII.sub_product,
                                                              'Uncoded') = ISNULL(ATT_PLCY.POLICY_SUBPRODUCT,
                                                              'Uncoded')
                                                              AND ISNULL(solII.lob_code,
                                                              'Uncoded') = ISNULL(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN,
                                                              'Uncoded')
                                                              AND ISNULL(solII.actuarial_lob,
                                                              'Uncoded') = ISNULL(ATT_PLCY.ACTUARIAL_LOB,
                                                              'Uncoded')
                                                              AND ISNULL(solII.US_business_type,
                                                              'Uncoded') = ISNULL(ATT_PLCY.US_BUSINESS_TYPE,
                                                              'Uncoded')
                                                              AND ISNULL(solII.transaction_ASLOB_code,
                                                              'Uncoded') = ISNULL(MP_TASLOB.TRANSACTION_ASLOB_NAME,
                                                              'Uncoded')
                                                              AND ISNULL(solII.assumed_or_direct,
                                                              'Uncoded') = ISNULL(pol.ASSMD_DIRECT_NAME,
                                                              'Uncoded')
							AND COALESCE(solII.InceptionFrom, pol.INCEPT__1, '1 Jan 1900') <= COALESCE(pol.INCEPT__1, '1 Jan 1900')
							AND COALESCE(solII.InceptionTo, pol.INCEPT__1, '1 Jan 1900') >= COALESCE(pol.INCEPT__1, '1 Jan 1900')
        OPTION  ( FORCE ORDER )


        UPDATE  rs
        SET     solvency_II_regulatory_key = RDU.solvency_II_regulatory_key
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS
                INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_rdu RDU ON RS.AUDIT_NBR = RDU.AUDIT_NBR
                                                              AND RS.STATSHEADERSEQ = RDU.STATSHEADERSEQ
                                                              AND RS.StatsSecSeq = RDU.StatsSecSeq
                                                              AND RS.StatsAmtSeq = RDU.StatsAmtSeq
                                                              AND RS.StatsPostingSeq = RDU.StatsPostingSeq
															  AND rs.accounting_period_date >= @vdt_partition_date

        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     solvency_II_regulatory_key = -9999
        WHERE   solvency_II_regulatory_key IS NULL
		AND accounting_period_date >= @vdt_partition_date
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

