-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_genius_gross_premiums_sap


CREATE   PROCEDURE legacy.usp_load_genius_gross_premiums_sap
AS
BEGIN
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
        @v_summary_data_found INT = 0 ,
        @v_start_date DATETIME = '1/1/1900' ,
        @v_start_period VARCHAR(8) = '1900/01'

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY

        BEGIN TRANSACTION

		DROP TABLE IF EXISTS #Parameters

		SELECT ProcessingDate = SYSDATETIME()
		INTO #Parameters

		-- get the period(s) available for processing
		DROP TABLE IF EXISTS #ProcessPeriod

		SELECT ges.AccountingPeriod
			,AccountingPeriodDate = CAST(ges.AccountingDate AS DATE)
			,IncludeCeded = CAST(MAX(CAST(ges.IsCeded AS TINYINT)) AS BIT)
			,IncludeGross = CAST(MAX(CAST(ges.IsGross AS TINYINT)) AS BIT)
		INTO #ProcessPeriod
		FROM AW_STG.sap.GeniusEarningsStage ges
		GROUP BY ges.AccountingPeriod
			,CAST(ges.AccountingDate AS DATE)

		DELETE ggps
		FROM AW_EDW.legacy.genius_gross_premiums_sap ggps
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = ggps.AccountingPeriodDate
			AND (pp.IncludeCeded = ggps.IsCeded
				OR pp.IncludeGross = ggps.IsGross)

        INSERT INTO aw_edw.legacy.genius_gross_premiums_sap

           (PolicyNumber
           ,OriginalCurrencyCode
           ,ParticipantCode
           ,ParticipantName
           ,TransactionBranchCode
           ,TransactionBranchName
           ,TransactionBranchGroup
           ,TRANSACTION_ASLOB_NAME
           ,AssumedDirectFlag
           ,RiskLocationState
           ,RiskLocationStateCode
           ,RiskLocationCountry
           ,TransactionInsurerCode
           ,TransactionInsurerName
           ,CededPolicyNumber
           ,PolicySectionDetailCode
           ,AdjAccountPeriod
           ,ICP
           ,RIPolicySectionDetailCode
           ,ICP_FLAG
           ,RIPolicySectionName
           ,TransactionAssuredCode
           ,TransactionAssuredName
           ,TransactionICPFlag
           ,TransactionICP
           ,AccountPeriod
		   ,AccountingPeriodDate
           ,TransactionLOBCode
           ,TransactionLOBName
           ,TransactionProdDeptCode
           ,TransactionProdDeptName
           ,solvency_II_regulatory_key
           ,C2
           ,C4
           ,C5
           ,C6
           ,C7
           ,C8
           ,C9
           ,C10
           ,C11
           ,C12
           ,C13
           ,C14
           ,C15
           ,C16
           ,C17
           ,AWAC_RI_OVERRIDE_USD
           ,CEDED_AWAC_RI_OVERRRIDE_USD
           ,CEDED_TAX_USD
           ,CEDED_PREM_TAX_DED_USD
           ,CEDED_PREM_ORIG
           ,CEDED_NET_PREM_ORIG
           ,CEDED_ACQUISITION_COST_ORIG
           ,CEDING_COMMISSION_ORIG
           ,SUBJECTPREMIUM_USD
           ,SUBJECTPREMIUM
           ,MBU
           ,L01
           ,L02
           ,L03
           ,L04
           ,L05
           ,L06
           ,L07
           ,L08
           ,L09
           ,L10
           ,GD1
           ,GD8
           ,RPTCURR1_CD
           ,RPTCURR1
           ,RPTCURR2_CD
           ,RPTCURR2
           ,BROKERAGE
           ,AWAC_RI_OVERRIDE
           ,REINSDESIGNATIONCODE1
           ,REINSDESIGNATIONCODE2
           ,ORIGN_BRKR_CD
           ,TransactionREVCD
		   ,CreatedDate
		   )

        SELECT  PolicyNumber = MP_POL.PLCY_NBR ,
                OriginalCurrencyCode = ATT_ORIG_CURR.ORIG_CURR_CD ,
                ParticipantCode = RTRIM(MAP_PARTICIPANT.PART_CD) ,
                ParticipantName = MAP_PARTICIPANT.PART_NAME ,
                TransactionBranchCode = MAP_TRX_BRCH.TXN_BRCH_CD ,
                TransactionBranchName = MAP_TRX_BRCH.TXN_BRCH_NAME ,
                TransactionBranchGroup = BrchGrp.BranchGroup ,
                TRANSACTION_ASLOB_NAME = TRANSACTION_ASLOB_NAME ,
                AssumedDirectFlag = MP_POL.ASSMD_DIRECT_NAME ,
                RiskLocationState = MP_POL.RISK_LOC_ST_NAME ,
                RiskLocationStateCode = MP_POL.RISK_LOC_ST_CD ,
                RiskLocationCountry = MP_POL.RISK_LOC_CTRY_NAME ,
                TransactionInsurerCode = TRX_INSURER.TRANSACTION_INSURER_CODE ,
                TransactionInsurerName = TRX_INSURER.TRANSACTION_INSURER_NAME ,
                CededPolicyNumber = MP_RI.PLCY_NBR ,
                PolicySectionDetailCode = MP_POL.MSTR_PLCY_CD_2 ,
                AdjAccountPeriod = REPLACE(ADJ_ACCT_PERIOD.MONTH_CODE, 'M', '/') ,
                ICP = ATT_PLCY.ICP ,
                RIPolicySectionDetailCode = MP_RI.MSTR_PLCY_CD_2 ,
                ICP_FLAG = ATT_PLCY.ICP_FLAG ,
                RIPolicySectionName = MP_RI.PLCY_SECT_NAME ,
                TransactionAssuredCode = TRX_ASSURED.TRANSACTION_ASSURED_CODE ,
                TransactionAssuredName = TRX_ASSURED.TRANSACTION_ASSURED_NAME ,
                TransactionICPFlag = TransactionICPFlag ,
                TransactionICP = CONVERT(DECIMAL(7,5),TransactionICP) ,
                AccountPeriod = REPLACE(MT_AP.MONTH_CODE, 'M', '/') ,
				AccountingPeriodDate = CAST(MT_AP.K1PERIOD_OF_TIME AS DATE),
                TransactionLOBCode = RTRIM(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN) ,
                TransactionLOBName = RTRIM(MAP_TRANS_LOB.TRANSACTION_LOB_NAME) ,
                TransactionProdDeptCode = RTRIM(RS.TXN_PROD_DEPT_CD) ,
                TransactionProdDeptName = RS.TXN_PROD_DEPT_NM ,
                solvency_II_regulatory_key = RS.solvency_II_regulatory_key ,
                C2 = SUM(RS.PREMIUMUSD) ,
                C4 = SUM(RS.CEDEDPREMIUMUSD) ,
                C5 = SUM(RS.PREMIUMUSD) + SUM(RS.CEDEDPREMIUMUSD) ,
                C6 = SUM(RS.NETPREMIUMUSD) ,
                C7 = SUM(RS.CEDEDNETPREMIUMUSD) ,
                C8 = SUM(RS.CEDING_COMMISSION_USD) ,
                C9 = SUM(RS.BROKERAGEUSD) ,
                C10 = SUM(RS.CEDED_BROKERAGE_USD) ,
                C11 = SUM(RS.COMMISSIONUSD) ,
                C12 = SUM(RS.CEDED_COMMISSION_USD) ,
                C13 = SUM(RS.ACQUISITION_COST_USD) ,
                C14 = SUM(RS.CEDED_ACQUISITION_COST_US) ,
                C15 = SUM(RS.PREMIUM) ,
                C16 = SUM(RS.COMMISION) ,
                C17 = SUM(RS.ACQUISITIONCOST) ,
                AWAC_RI_OVERRIDE_USD = SUM(RS.AWAC_RI_OVERRIDE_USD) ,
                CEDED_AWAC_RI_OVERRRIDE_USD = SUM(RS.CEDED_AWAC_RI_OVERRRIDE_U),
                CEDED_TAX_USD = SUM(RS.CEDED_TAX_USD) ,
                CEDED_PREM_TAX_DED_USD = SUM(RS.CEDED_PREM_TAX_DED_USD) ,
                CEDED_PREM_ORIG = SUM(RS.CEDEDPREMIUM) ,
                CEDED_NET_PREM_ORIG = SUM(RS.CEDEDNETPREMIUM) ,
                CEDED_ACQUISITION_COST_ORIG = SUM(RS.CEDED_ACQUISITION_COST) ,
                CEDING_COMMISSION_ORIG = SUM(RS.CEDING_COMMISSION) ,
                SUBJECTPREMIUM_USD = SUM(ISNULL(RS.DRW_SUBJECT_PREMIUM_USD,0)) ,
                SUBJECTPREMIUM = SUM(ISNULL(RS.DRW_SUBJECT_PREMIUM_ORIG,0)) ,
                MBU = RS.MBU ,
                L01 = RS.L01 ,
                L02 = RS.L02 ,
                L03 = RS.L03 ,
                L04 = RS.L04 ,
                L05 = RS.L05 ,
                L06 = RS.L06 ,
                L07 = RS.L07 ,
                L08 = RS.L08 ,
                L09 = RS.L09 ,
                L10 = RS.L10 ,
                GD1 = RS.GD1 ,
                GD8 = RS.GD8 ,
                RPTCURR1_CD = RS.RPTCURR1_CD ,
                RPTCURR1 = RS.RPTCURR1 ,
                RPTCURR2_CD = RS.RPTCURR2_CD ,
                RPTCURR2 = RS.RPTCURR2 ,
                BROKERAGE = SUM(RS.BROKERAGE) ,
                AWAC_RI_OVERRIDE = SUM(RS.AWAC_RI_OVERRIDE),
                REINSDESIGNATIONCODE1 = RS.REINSDESIGNATIONCODE1,
                REINSDESIGNATIONCODE2 = RS.REINSDESIGNATIONCODE2,
                ORIGN_BRKR_CD = ISNULL(OBRK.ORIGN_BRKR_CD ,'-9999'),
                TransactionREVCD = case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end
				,CreatedDate = prm.ProcessingDate

        FROM    EDW_PREPROD.WHSUSR.RS_Direct_Underwriting RS
		CROSS JOIN #Parameters prm
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = rs.accounting_period_date

                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP_POL ON RS.DIRECT_MSTR_PLCY_OID = MP_POL.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MP_POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME ADJ_ACCT_PERIOD ON RS.ADJ_ACCT_PERIOD_MONTH__OI = ADJ_ACCT_PERIOD.BE_ID AND ADJ_ACCT_PERIOD.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI MP_RI ON RS.CEDED_MSTR_PLCY_OID = MP_RI.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON RS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.cognos.att_rev_cd REV ON RS.REV_CD_OID = REV.OLD_BE_ID AND REV.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ATT_ORIG_CURR ON RS.ORIG_ORIG_CURR_OID = ATT_ORIG_CURR.BE_ID AND ATT_ORIG_CURR.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON RS.PART_OID = MAP_PARTICIPANT.BE_ID AND MAP_PARTICIPANT.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MP_TASLOB ON RS.TRANSACTION_ASLOB_OID = MP_TASLOB.BE_ID AND MP_TASLOB.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON RS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW TRX_ASSURED ON RS.TRANSACTION_ASSURED_OID = TRX_ASSURED.BE_ID AND TRX_ASSURED.END_DATE = '12/31/9999'
                LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIG_BRKR OBRK ON RS.ORIGN_BRKR_OID = OBRK.BE_ID AND OBRK.END_DATE ='12/31/9999'
                LEFT OUTER JOIN EDW_STAGING.dbo.tmp_Branches BrchGrp ON MAP_TRX_BRCH.TXN_BRCH_CD COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch

        where rs.source_key = 2
			AND ((pp.IncludeCeded = 1 AND NULLIF(MP_RI.MSTR_PLCY_CD_2, 'Not classified at this level') IS NOT NULL)
				OR (pp.IncludeGross = 1 AND NULLIF(MP_RI.MSTR_PLCY_CD_2, 'Not classified at this level') IS NULL))


			AND (PREMIUMUSD <> 0 or NETPREMIUMUSD <> 0 or BROKERAGEUSD <> 0 or COMMISSIONUSD <> 0 or ACQUISITION_COST_USD <> 0 or PREMIUM <> 0 or COMMISION <> 0 or ACQUISITIONCOST <> 0 or
              CEDEDPREMIUMUSD <> 0 or CEDEDNETPREMIUMUSD <> 0 or CEDING_COMMISSION_USD <> 0 or CEDED_BROKERAGE_USD <> 0 or CEDED_COMMISSION_USD <> 0 or CEDED_ACQUISITION_COST_US <> 0 or
              AWAC_RI_OVERRIDE_USD <> 0 or CEDED_AWAC_RI_OVERRRIDE_U <> 0 or CEDED_TAX_USD <> 0 or CEDED_PREM_TAX_DED_USD <> 0 or CEDEDPREMIUM <> 0 or CEDEDNETPREMIUM <> 0 or
              CEDED_ACQUISITION_COST <> 0 or CEDING_COMMISSION <> 0 or DRW_SUBJECT_PREMIUM_USD <> 0 or DRW_SUBJECT_PREMIUM_ORIG <> 0 or BROKERAGE <> 0 or AWAC_RI_OVERRIDE <> 0)

        GROUP BY prm.ProcessingDate,
			MP_POL.PLCY_NBR ,
                 MP_POL.MSTR_PLCY_CD_2 ,
                 MP_POL.ASSMD_DIRECT_NAME ,
                 MP_POL.RISK_LOC_ST_NAME ,
                 MP_POL.RISK_LOC_ST_CD ,
                 MP_POL.RISK_LOC_CTRY_NAME ,
                 MP_RI.PLCY_NBR ,
                 MP_RI.MSTR_PLCY_CD_2 ,
                 MP_RI.PLCY_SECT_NAME ,
                 ATT_PLCY.ICP ,
                 ATT_PLCY.ICP_FLAG ,
                 MAP_TRX_BRCH.TXN_BRCH_CD ,
                 MAP_TRX_BRCH.TXN_BRCH_NAME ,
                 BrchGrp.BranchGroup ,
                 ATT_ORIG_CURR.ORIG_CURR_CD ,
                 RTRIM(MAP_PARTICIPANT.PART_CD) ,
                 MAP_PARTICIPANT.PART_NAME ,
                 TRANSACTION_ASLOB_NAME ,
                 TRX_INSURER.TRANSACTION_INSURER_CODE ,
                 TRX_INSURER.TRANSACTION_INSURER_NAME ,
                 TRX_ASSURED.TRANSACTION_ASSURED_CODE ,
                 TRX_ASSURED.TRANSACTION_ASSURED_NAME ,
                 TransactionICPFlag ,
                 TransactionICP ,
                 ADJ_ACCT_PERIOD.MONTH_CODE ,
                 MT_AP.MONTH_CODE ,
				 CAST(MT_AP.K1PERIOD_OF_TIME AS DATE),
                 RTRIM(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN) ,
                 RTRIM(MAP_TRANS_LOB.TRANSACTION_LOB_NAME) ,
                 RTRIM(RS.TXN_PROD_DEPT_CD) ,
                 RS.TXN_PROD_DEPT_NM ,
                 RS.solvency_II_regulatory_key ,
                 RS.MBU,
                 RS.L01,
                 RS.L02,
                 RS.L03,
                 RS.L04,
                 RS.L05,
                 RS.L06,
                 RS.L07,
                 RS.L08,
                 RS.L09,
                 RS.L10,
                 RS.GD1,
                 RS.GD8,
                 RS.RPTCURR1_CD,
                 RS.RPTCURR1,
                 RS.RPTCURR2_CD,
                 RS.RPTCURR2,
                 RS.REINSDESIGNATIONCODE1,
                 RS.REINSDESIGNATIONCODE2,
                 OBRK.ORIGN_BRKR_CD,
                 case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end

			/*Gather info for etl_controller*/

        SET @v_rows_processed = ROWCOUNT_BIG()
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
            @pn_error_number = @v_error, @ps_comment = NULL,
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
END
