-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_RECOVERABLES


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_RECOVERABLES
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_RECOVERABLES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_RECOVERABLES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;
	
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

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_BASE;
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_UNALLOCATED;
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_UNALLOCATED1;
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_CEDEDPRM;
			    
			/* ------------------------
			Recoverables Base - Losses
			*/ 
        INSERT  EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_BASE
                ( CededPolicyNumber ,
                  BranchName ,
                  DirectProductGroupName ,
                  CededProductGroupName ,
                  ParticipantName ,
                  CededLossALAEreserveOriginal ,
                  CededLossALAEreserveUSDFX ,
                  CededLossALAEreserveUSDFXPart ,
                  CededLossALAEPaidUSD ,
                  CededLossALAEPaidUSDPart ,
                  ClaimOriginalCurrencyCode ,
                  ClaimsReportingMonth ,
                  FacORTreaty
                )
                SELECT  mpr.PLCY_NBR AS CededPolicyNumber ,
                        mpd.BRANCH_NAME AS BranchName ,
                        mpd.PLCY_PROD_GRP_NAME AS DirectProductGroupName ,
                        mpr.PLCY_PROD_GRP_NAME AS CededProductGroupName ,
                        part.ParticipantName ,
                        SUM(rs.CLM_RES_RI_ORIG) AS CededLossALAEreserveOriginal ,
                        SUM(rs.CLM_RES_RI_ORIG * fx.ExchangeRate) AS CededLossALAEreserveUSDFX ,
                        SUM(rs.CLM_RES_RI_ORIG * fx.ExchangeRate
                            * ( part.ParticipantPercentExcludingAW / 100 )) AS CededLossALAEreserveUSDFXPart ,
                        SUM(rs.CLM_PD_RI_USD) AS CededLossALAEPaidUSD ,
                        SUM(rs.CLM_PD_RI_USD
                            * ( part.ParticipantPercentExcludingAW / 100 )) AS CededLossALAEPaidUSDPart ,
                        origcurr.ORIG_CURR_CD AS ClaimOriginalCurrencyCode ,
                        mta.YEAR_CODE COLLATE Latin1_General_CI_AI + '/'
                        + CASE WHEN LEN(mta.MONTH_OF_YEAR_CODE) = 2
                               THEN mta.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                               ELSE '0' + mta.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                          END AS ClaimsReportingMonth ,
                        CASE WHEN mpr.PLCY_TYPE_CD = 'TTY' THEN 'Treaty' ELSE 'Fac' END AS FacORTreaty
                FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI mpr ON mpr.BE_ID = rs.CEDED_MSTR_PLCY_OID
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_AUTH_STATUS auth ON auth.BE_ID = rs.AUTH_STATUS_OID
                                                              AND auth.END_DATE = '12/31.9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_OS_STATUS oss ON oss.BE_ID = rs.OS_STATUS_OID
                                                              AND oss.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG amtr ON amtr.BE_ID = rs.AMOUNT_RETAINED_FLAG_OID
                                                              AND amtr.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY origcurr ON origcurr.BE_ID = rs.ORIG_ORIG_CURR_OID
                                                              AND origcurr.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME mta ON mta.BE_ID = rs.REPORTING_DAY__OID
                        LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON fx.CurrencyCode = origcurr.ORIG_CURR_CD
                                                              AND fx.ExchangeRateDate = mta.YEAR_CODE COLLATE Latin1_General_CI_AI
                                                              + '/'
                                                              + CASE
                                                              WHEN LEN(mta.MONTH_OF_YEAR_CODE) = 2
                                                              THEN mta.MONTH_OF_YEAR_CODE
                                                              ELSE '0'
                                                              + mta.MONTH_OF_YEAR_CODE
                                                              END
                        INNER JOIN EDW_PREPROD.dbo.LOOKUP_PARTICIPATION part ON part.PolicyNumber = mpr.PLCY_NBR
                WHERE   auth.AUTH_STATUS_NAME <> 'Cancelled'
                        AND oss.OS_STATUS_NAME <> 'O/S Rejected'
                        AND mpr.PLCY_NBR NOT LIKE 'NET%'
                        AND mpr.PLCY_NBR <> 'FP000347/001'
                        AND amtr.BE_NAME <> 'Retained'
                        AND mpd.policy_source not in ('DRAGON','OPENBOX')
                        AND part.HasMinors = 'N'
                        AND part.ParticipationGroupTitle <> '2nd RI         '
						-------
                GROUP BY mpr.PLCY_NBR ,
                        origcurr.ORIG_CURR_CD ,
                        mta.YEAR_CODE COLLATE Latin1_General_CI_AI + '/'
                        + CASE WHEN LEN(mta.MONTH_OF_YEAR_CODE) = 2
                               THEN mta.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                               ELSE '0' + mta.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                          END ,
                        CASE WHEN mpr.PLCY_TYPE_CD = 'TTY' THEN 'Treaty' ELSE 'Fac' END ,
                        mpd.BRANCH_NAME ,
                        mpd.PLCY_PROD_GRP_NAME ,
                        mpr.PLCY_PROD_GRP_NAME ,
                        part.ParticipantName;
 
 
 
			 /* ------------------------
			Recoverables Allocations
			*/ 
        INSERT  EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_UNALLOCATED
                ( CededPolicyNumber ,
                  Total_Unallocated_Amount__USD ,
                  Transaction_Audit_Number ,
                  AccountingPeriod ,
                  FacORTreaty ,
                  PLCY_PROD_GRP_NAME ,
                  CededProductGroupName
                )
                SELECT  cpr.PLCY_NBR AS CededPolicyNumber ,
                        SUM(rs.TOT_UNALLOCATED_USD) AS Total_Unallocated_Amount__USD ,
                        rs.AuditNumber AS Transaction_Audit_Number ,
                        mtap.YEAR_CODE COLLATE Latin1_General_CI_AI + '/'
                        + CASE WHEN ( LEN(mtap.MONTH_OF_YEAR_CODE) = 2 )
                               THEN mtap.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                               ELSE '0' + mtap.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                          END AS AccountingPeriod ,
                        CASE WHEN cpr.PLCY_TYPE_CD = 'TTY' THEN 'Treaty' ELSE 'Fac' END AS FacORTreaty ,
                        mpd.PLCY_PROD_GRP_NAME ,
                        cpr.PLCY_PROD_GRP_NAME AS CededProductGroupName
                FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
                        INNER JOIN ( SELECT AUDIT_NBR ,
                                            PLCY_NBR ,
                                            PLCY_TYPE_CD ,
                                            PLCY_PROD_GRP_NAME
                                     FROM   EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rsu
                                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI mpr ON mpr.BE_ID = rsu.CEDED_MSTR_PLCY_OID
                                     WHERE  AUDIT_NBR NOT LIKE 'd%'
                                   ) cpr ON cpr.AUDIT_NBR = rs.AuditNumber
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON mtap.BE_ID = rs.ACCOUNTING_PERIOD_MONTH__
                        INNER JOIN EDW_PREPROD.dbo.MAP_JOURNAL_TYPE jnl ON jnl.BE_ID = rs.JRNL_OID
                                                              AND jnl.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.MAP_GROSS_RI grii ON grii.BE_ID = rs.GROSS_RI_OID
                                                              AND grii.END_DATE = '12/31/9999'
                WHERE   jnl.JRNL_NAME = 'claim'
                        AND grii.GROSS_RI_NAME = 'RI'
                GROUP BY rs.AuditNumber ,
                        mtap.YEAR_CODE ,
                        mtap.MONTH_OF_YEAR_CODE ,
                        cpr.PLCY_NBR ,
                        cpr.PLCY_TYPE_CD ,
                        mpd.PLCY_PROD_GRP_NAME ,
                        cpr.PLCY_PROD_GRP_NAME; 

        INSERT  EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_UNALLOCATED1
                ( CededPolicyNumber ,
                  Total_Unallocated_Amount__USD ,
                  Transaction_Audit_Number ,
                  AccountingPeriod ,
                  FacORTreaty ,
                  PLCY_PROD_GRP_NAME ,
                  CededProductGroupName ,
                  SettlementDue_DT ,
                  TransactionBranch
                )
                SELECT  rs.TRANS_REF1 AS CededPolicyNumber ,
                        rs.TOT_UNALLOCATED_USD AS Total_Unallocated_Amount__USD ,
                        rs.AuditNumber AS Transaction_Audit_Number ,
                        mtap.YEAR_CODE COLLATE Latin1_General_CI_AI + '/'
                        + CASE WHEN ( LEN(mtap.MONTH_OF_YEAR_CODE) = 2 )
                               THEN mtap.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                               ELSE '0' + mtap.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                          END AS AccountingPeriod ,
                        CASE WHEN cpr.PLCY_TYPE_CD = 'TTY' THEN 'Treaty' ELSE 'Fac' END AS FacORTreaty ,
                        mpd.PLCY_PROD_GRP_NAME ,
                        'xxx' AS CededProductGroupName ,
                        SettlementDue_DT ,
                        CASE WHEN am.ACCT_BRCH_NAME = 'Uncoded'
                             THEN CASE WHEN mtb.TXN_BRCH_NAME = 'Uncoded'
                                       THEN mpd.BRANCH_NAME
                                       ELSE mtb.TXN_BRCH_NAME
                                  END
                             ELSE am.ACCT_BRCH_NAME
                        END
                FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
                        INNER JOIN ( SELECT DISTINCT
                                            PLCY_NBR ,
                                            PLCY_TYPE_CD ,
                                            PLCY_PROD_GRP_NAME
                                     FROM   EDW_PREPROD.dbo.MAP_POLICY_RI mpr
                                   ) cpr ON cpr.PLCY_NBR = rs.TRANS_REF1
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON mtap.BE_ID = rs.ACCOUNTING_PERIOD_MONTH__
                        INNER JOIN EDW_PREPROD.dbo.MAP_JOURNAL_TYPE jnl ON jnl.BE_ID = rs.JRNL_OID
                                                              AND jnl.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.MAP_GROSS_RI grii ON grii.BE_ID = rs.GROSS_RI_OID
                                                              AND grii.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH mtb ON mtb.BE_ID = rs.TXN_BRCH_OID
                                                              AND mtb.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW am ON am.BE_ID = rs.ACCT_MSTR_OID
                                                              AND am.END_DATE = '12/31/9999'
                WHERE   jnl.JRNL_NAME = 'claim'
                        AND grii.GROSS_RI_NAME = 'RI'
                        AND mpd.policy_source <> 'DRAGON';
  
  
			 /* ------------------------
			Recoverables Ceded Premiums
			*/ 
        SELECT  mpr.PLCY_NBR AS CededPolicyNumber ,
                sum(rs.CEDEDPREMIUMUSD) as  CEDEDPREMIUMUSD,
                mpd.PLCY_PROD_GRP_NAME AS ProductGroupName ,
                mpd.BRANCH_NAME AS BranchName ,
                mtap.YEAR_CODE COLLATE Latin1_General_CI_AI + '/'
                + CASE WHEN ( LEN(mtap.MONTH_OF_YEAR_CODE) = 2 )
                       THEN mtap.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                        ELSE '0' + mtap.MONTH_OF_YEAR_CODE COLLATE Latin1_General_CI_AI
                   END AS AccountingPeriodCutoff ,
                CASE WHEN mpr.PLCY_TYPE_CD = 'TTY' THEN 'Treaty' ELSE 'Fac' END AS FacORTreaty
		INTO	#LOOKUP_RECOVERABLES_CEDEDPRM
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI mpr ON rs.CEDED_MSTR_PLCY_OID = mpr.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON rs.ADJ_ACCT_PERIOD_MONTH__OI = mtap.BE_ID
        WHERE   mpr.PLCY_NBR NOT LIKE 'NET%'
                AND mpr.PLCY_NBR <> 'FP000347/001'
                AND mpd.policy_source not in ('DRAGON','OPENBOX')
        GROUP BY mpr.PLCY_NBR ,
                 mpd.PLCY_PROD_GRP_NAME ,
                 mtap.YEAR_CODE ,
                 mtap.MONTH_OF_YEAR_CODE ,
                 mpd.BRANCH_NAME ,
                 mpr.PLCY_TYPE_CD

        INSERT  EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_CEDEDPRM
                ( CededPolicyNumber ,
                  CededPremiumUSD ,
                  CededPremiumUSDPart ,
                  ProductGroupName ,
                  ParticipantName ,
                  BranchName ,
                  AccountingPeriodCutoff ,
                  FacORTreaty
                )
                SELECT  mpr.CededPolicyNumber ,
                        SUM(mpr.CEDEDPREMIUMUSD) AS CededPremiumUSD ,
                        SUM(mpr.CEDEDPREMIUMUSD * ( part.ParticipantPercentExcludingAW / 100 )) AS CededPremiumUSDPart ,
                        mpr.ProductGroupName ,
                        part.ParticipantName ,
                        mpr.BranchName ,
                        mpr.AccountingPeriodCutoff ,
                        mpr.FacORTreaty
                FROM    #LOOKUP_RECOVERABLES_CEDEDPRM mpr
                        INNER JOIN EDW_PREPROD.dbo.LOOKUP_PARTICIPATION part ON part.PolicyNumber = mpr.CededPolicyNumber
                WHERE   part.HasMinors = 'N' AND part.ParticipationGroupTitle <> '2nd RI         '
                GROUP BY mpr.CededPolicyNumber ,
                        mpr.ProductGroupName ,
                        part.ParticipantName ,
                        mpr.BranchName ,
                        mpr.AccountingPeriodCutoff ,
                        mpr.FacORTreaty
                HAVING  SUM(mpr.CEDEDPREMIUMUSD * ( part.ParticipantPercentExcludingAW / 100 )) <> 0;
							  
        DELETE  FROM EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_CEDEDPRM
        WHERE   CededPolicyNumber = 'T000001'
                AND ProductGroupName = 'CASUALTY';
        DELETE  FROM EDW_PREPROD.dbo.LOOKUP_RECOVERABLES_CEDEDPRM
        WHERE   CededPolicyNumber = 'HSB_AWAU'
                AND ProductGroupName = 'CASUALTY';


		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

