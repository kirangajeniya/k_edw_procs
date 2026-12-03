-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_websure_premiums_sap


CREATE     PROCEDURE [legacy].[usp_load_websure_premiums_sap]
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
        @v_object_name VARCHAR(50),
        @v_summary_data_found INT = 0,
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
		FROM AW_STG.sap.websure_earnings_final ges
		--AW_STG.[sap].[WebsureEarnings_Final] ges
		GROUP BY ges.AccountingPeriod
			,CAST(ges.AccountingDate AS DATE)

		DELETE gps
		FROM AW_EDW.legacy.websure_premiums_sap gps
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = gps.[Accounting Period Date]
			AND (pp.IncludeCeded = gps.IsCeded
				OR pp.IncludeGross = gps.IsGross)

		INSERT INTO aw_edw.legacy.websure_premiums_sap
				   ([Policy Number]
				   ,[AccountingPeriod]
				   ,[NullHandler]
				   ,[Accounting Period Date]
				   ,[OriginalCurrencyCode]
				   ,[TransactionBranchCode]
				   ,[TransactionBranchName]
				   ,[TransactionBranchGroup]
				   ,[ParticipantCode]
				   ,[ParticipantName]
				   ,[CededPolicyNumber]
				   ,[PolicySectionDetailCode]
				   ,[TransactionASLOB]
				   ,[AssumedDirectFlag]
				   ,[RiskLocationState]
				   ,[RiskLocationStateCode]
				   ,[RiskLocationCountry]
				   ,[TransactionInsurerCode]
				   ,[TransactionInsurerName]
				   ,[Earned Premium (USD)]
				   ,[Earned Ceded Premium (USD)]
				   ,[Earned Premium Plus Earned Ceded (USD)]
				   ,[Earned Premium (Original)]
				   ,[Earned Ceded Premium (Original)]
				   ,[Earned Acquisition Cost (USD)]
				   ,[Earned Ceded Acquisition Cost (USD)]
				   ,[Earned Acquisition Cost (Original)]
				   ,[Earned Ceded Acquisition Cost (Original)]
				   ,[Premium (USD)]
				   ,[Ceded Premium (USD)]
				   ,[PremiumPlusCeded]
				   ,[Net Premium (USD)]
				   ,[Ceded Net Premium (USD)]
				   ,[Ceding Commission (USD)]
				   ,[Brokerage (USD)]
				   ,[Ceded Brokerage (USD)]
				   ,[Commission (USD)]
				   ,[Ceded Commission (USD)]
				   ,[Acquisition Cost (USD)]
				   ,[Ceded Acquisition Cost (USD)]
				   ,[Premium (Original)]
				   ,[Commission (Original)]
				   ,[Acquisition Cost (Original)]
				   ,[AWAC RI Override (USD)]
				   ,[Ceded AWAC RI Override (USD)]
				   ,[Ceded Tax (USD)]
				   ,[Ceded Premium Tax Deduction (USD)]
				   ,[Ceded Premium (Original)]
				   ,[Ceded Net Premium (Original)]
				   ,[Ceded Acquisition Cost (Original)]
				   ,[Ceding Commission (Original)]
				   ,[AdjAccountPeriod]
				   ,[ICP]
				   ,[ICP_FLAG]
				   ,[RIPolicySectionDetailCode]
				   ,[TransactionAssuredCode]
				   ,[TransactionAssuredName]
				   ,[RIPolicySectionName]
				   ,[TransactionICPFlag]
				   ,[TransactionICP]
				   ,[TransactionLOBCode]
				   ,[TransactionLOBName]
				   ,[TransactionProdDeptCode]
				   ,[TransactionProdDeptName]
				   ,[solvency_II_regulatory_key]
				   ,[SUBJECTPREMIUM]
				   ,[SUBJECTPREMIUM_ORIG]
				   ,[MBU]
				   ,[L01]
				   ,[L02]
				   ,[L03]
				   ,[L04]
				   ,[L05]
				   ,[L06]
				   ,[L07]
				   ,[L08]
				   ,[L09]
				   ,[L10]
				   ,[GD1]
				   ,[GD8]
				   ,[RPTCURR1_CD]
				   ,[RPTCURR1]
				   ,[RPTCURR2_CD]
				   ,[RPTCURR2]
				   ,[EarnedPremRPTCURR1]
				   ,[EarnedAcquisitionCostRPTCURR1]
				   ,[EarnedCededPremRPTCURR1]
				   ,[EarnedCededAcquisitionCostRPTCURR1]
				   ,[EarnedPremRPTCURR2]
				   ,[EarnedAcquisitionCostRPTCURR2]
				   ,[EarnedCededPremRPTCURR2]
				   ,[EarnedCededAcquisitionCostRPTCURR2]
				   ,[BROKERAGE]
				   ,[AWAC_RI_OVERRIDE]
				   ,REINSDESIGNATIONCODE1
				   ,REINSDESIGNATIONCODE2
				   ,ORIGN_BRKR_CD
				   ,TransactionREVCD
				   ,CreatedDate
				   )

        SELECT  tmp_ep.PolicyNumber ,
                tmp_ep.AccountingPeriod ,
                tmp_ep.AccountingPeriod AS NullHandler ,
                tmp_ep.AccountingDate AS [Accounting Period Date] ,
                tmp_ep.OriginalCurrencyCode ,
                tmp_ep.TransactionBranchCode ,
                tmp_ep.TransactionBranchName ,
                tmp_ep.TransactionBranchGroup ,
                tmp_ep.ParticipantCode ,
                tmp_ep.ParticipantName ,
                tmp_ep.CededPolicyNumber ,
                tmp_ep.PolicySectionDetailCode ,
                tmp_ep.TransactionASLOB ,
                tmp_ep.AssumedDirectFlag ,
                tmp_ep.RiskLocationState ,
                tmp_ep.RiskLocationStateCode ,
                tmp_ep.RiskLocationCountry ,
                tmp_ep.TransactionInsurerCode ,
                tmp_ep.TransactionInsurerName ,

                tmp_ep.EarnedPremUSD ,
                tmp_ep.EarnedCededPremUSD ,
                tmp_ep.EarnedPremUSD + tmp_ep.EarnedCededPremUSD ,
                tmp_ep.EarnedPremOrig ,
                tmp_ep.EarnedCededPremOrig ,
                tmp_ep.EarnedAcquisitionCostUSD ,
                tmp_ep.EarnedCededAcquisitionCostUSD ,
                tmp_ep.EarnedAcquisitionCostOrig ,
                tmp_ep.EarnedCededAcquisitionCostOrig ,

                ISNULL(tmp_GP.C2,0) AS [Premium (USD)] ,
                ISNULL(tmp_GP.C4,0) AS [Ceded Premium (USD)] ,
                ISNULL(tmp_GP.C5,0) AS PremiumPlusCeded ,
                ISNULL(tmp_GP.C6,0) AS [Net Premium (USD)] ,
                ISNULL(tmp_GP.C7,0) AS [Ceded Net Premium (USD)] ,
                ISNULL(tmp_GP.C8,0) AS [Ceding Commission (USD)] ,
                ISNULL(tmp_GP.C9,0) AS [Brokerage (USD)] ,
                ISNULL(tmp_GP.C10,0) AS [Ceded Brokerage (USD)] ,
                ISNULL(tmp_GP.C11,0) AS [Commission (USD)] ,
                ISNULL(tmp_GP.C12,0) AS [Ceded Commission (USD)] ,
                ISNULL(tmp_GP.C13,0) AS [Acquisition Cost (USD)] ,
                ISNULL(tmp_GP.C14,0) AS [Ceded Acquisition Cost (USD)] ,
                ISNULL(tmp_GP.C15,0) AS [Premium (Original)] ,
                ISNULL(tmp_GP.C16,0)  AS [Commission (Original)] ,
                ISNULL(tmp_GP.C17,0) AS [Acquisition Cost (Original)] ,
                ISNULL(tmp_GP.AWAC_RI_OVERRIDE_USD,0) AS [AWAC RI Override (USD)] ,
                ISNULL(tmp_GP.CEDED_AWAC_RI_OVERRRIDE_USD,0) AS [Ceded AWAC RI Override (USD)] ,
                ISNULL(tmp_GP.CEDED_TAX_USD,0) AS [Ceded Tax (USD)] ,
                ISNULL(tmp_GP.CEDED_PREM_TAX_DED_USD,0) AS [Ceded Premium Tax Deduction (USD)] ,
                ISNULL(tmp_GP.CEDED_PREM_ORIG,0) AS [Ceded Premium (Original)] ,
                ISNULL(tmp_GP.CEDED_NET_PREM_ORIG,0) AS [Ceded Net Premium (Original)] ,
                ISNULL(tmp_GP.CEDED_ACQUISITION_COST_ORIG,0) AS [Ceded Acquisition Cost (Original)] ,
                ISNULL(tmp_GP.CEDING_COMMISSION_ORIG,0) AS [Ceding Commission (Original)] ,

                tmp_ep.AdjAccountPeriod ,
                TMP_GP.ICP ,
                TMP_GP.ICP_FLAG ,

                tmp_ep.RIPolicySectionDetailCode ,
                tmp_ep.TransactionAssuredCode ,
                tmp_ep.TransactionAssuredName ,
                tmp_ep.RIPolicySectionName ,
                tmp_ep.TransactionICPFlag ,
                tmp_ep.TransactionICP ,
                tmp_ep.TransactionLOBCode ,
                tmp_ep.TransactionLOBName ,
                tmp_ep.TransactionProdDeptCode ,
                tmp_ep.TransactionProdDeptName ,
                tmp_ep.solvency_II_regulatory_key ,
                ISNULL(tmp_GP.SUBJECTPREMIUM_USD,0) AS SUBJECTPREMIUM ,
                ISNULL(tmp_GP.SUBJECTPREMIUM,0) AS SUBJECTPREMIUM_ORIG ,

                tmp_ep.MBU ,
                tmp_ep.L01 ,
                tmp_ep.L02 ,
                tmp_ep.L03 ,
                tmp_ep.L04 ,
                tmp_ep.L05 ,
                tmp_ep.L06 ,
                tmp_ep.L07 ,
                tmp_ep.L08 ,
                tmp_ep.L09 ,
                tmp_ep.L10 ,
                tmp_ep.GD1 ,
                tmp_ep.GD8 ,
                tmp_ep.RPTCURR1_CD ,
                ISNULL(tmp_GP.RPTCURR1,0) AS RPTCURR1 ,
                tmp_ep.RPTCURR2_CD ,
                ISNULL(tmp_GP.RPTCURR2,0) AS RPTCURR2 ,
                tmp_ep.EarnedPremRPTCURR1 ,
                tmp_ep.EarnedAcquisitionCostRPTCURR1 ,
                tmp_ep.EarnedCededPremRPTCURR1 ,
                tmp_ep.EarnedCededAcquisitionCostRPTCURR1 ,
                tmp_ep.EarnedPremRPTCURR2 ,
                tmp_ep.EarnedAcquisitionCostRPTCURR2 ,
                tmp_ep.EarnedCededPremRPTCURR2 ,
                tmp_ep.EarnedCededAcquisitionCostRPTCURR2 ,
                ISNULL(tmp_GP.BROKERAGE,0) AS BROKERAGE ,
                ISNULL(tmp_GP.AWAC_RI_OVERRIDE,0) AS AWAC_RI_OVERRIDE ,
                tmp_ep.REINSDESIGNATIONCODE1 ,
                tmp_ep.REINSDESIGNATIONCODE2 ,
                tmp_ep.ORIGN_BRKR_CD ,
                tmp_ep.TransactionREVCD
				,CreatedDate = prm.ProcessingDate

        FROM aw_edw.legacy.websure_earned_premiums_sap tmp_ep
		CROSS JOIN #Parameters prm
        INNER JOIN #ProcessPeriod pp
            ON pp.AccountingPeriodDate = tmp_ep.AccountingDate
			AND (pp.IncludeCeded = tmp_ep.IsCeded
				OR pp.IncludeGross = tmp_ep.IsGross)

                LEFT OUTER JOIN aw_edw.legacy.websure_gross_premiums_sap tmp_GP

                     ON tmp_ep.PolicySectionDetailCode = tmp_GP.PolicySectionDetailCode
                    AND tmp_ep.RIPolicySectionDetailCode = tmp_GP.RIPolicySectionDetailCode
                    AND tmp_ep.PolicyNumber = tmp_GP.PolicyNumber
                    AND tmp_ep.ParticipantCode = tmp_GP.ParticipantCode
                    AND tmp_ep.OriginalCurrencyCode = tmp_GP.OriginalCurrencyCode
                    AND tmp_ep.TransactionASLOB = tmp_GP.TRANSACTION_ASLOB_NAME
                    AND tmp_ep.TransactionBranchCode = tmp_GP.TransactionBranchCode
                    AND tmp_ep.TransactionInsurerCode = tmp_GP.TransactionInsurerCode
                    AND tmp_ep.TransactionAssuredCode = tmp_GP.TransactionAssuredCode
                    AND tmp_ep.TransactionLOBCode = tmp_GP.TransactionLOBCode
                    AND tmp_ep.TransactionICPFlag = tmp_GP.TransactionICPFlag
                    AND tmp_ep.TransactionICP = tmp_GP.TransactionICP
                    AND tmp_ep.TransactionProdDeptCode = tmp_GP.TransactionProdDeptCode
                    AND tmp_ep.solvency_II_regulatory_key = tmp_GP.solvency_II_regulatory_key
                    AND tmp_ep.AccountingPeriod = tmp_GP.AccountPeriod
                    AND tmp_ep.AdjAccountPeriod = tmp_GP.AdjAccountPeriod
                    AND isnull(tmp_ep.MBU,'-99') = isnull(tmp_gp.MBU,'-99')
                    AND isnull(tmp_ep.L01,'-99') = isnull(tmp_gp.L01,'-99')
                    AND isnull(tmp_ep.L02,'-99') = isnull(tmp_gp.L02,'-99')
                    AND isnull(tmp_ep.L03,'-99') = isnull(tmp_gp.L03,'-99')
                    AND isnull(tmp_ep.L04,'-99') = isnull(tmp_gp.L04,'-99')
                    AND isnull(tmp_ep.L05,'-99') = isnull(tmp_gp.L05,'-99')
                    AND isnull(tmp_ep.L06,'-99') = isnull(tmp_gp.L06,'-99')
                    AND isnull(tmp_ep.L07,'-99') = isnull(tmp_gp.L07,'-99')
                    AND isnull(tmp_ep.L08,'-99') = isnull(tmp_gp.L08,'-99')
                    AND isnull(tmp_ep.L09,'-99') = isnull(tmp_gp.L09,'-99')
                    AND isnull(tmp_ep.L10,'-99') = isnull(tmp_gp.L10,'-99')
                    AND isnull(tmp_ep.GD1,'-99') = isnull(tmp_gp.GD1,'-99')
                    AND isnull(tmp_ep.GD8,'-99') = isnull(tmp_gp.GD8,'-99')
                    AND isnull(tmp_ep.RPTCURR1_CD,'-99') = isnull(tmp_gp.RPTCURR1_CD,'-99')
                    AND isnull(tmp_ep.RPTCURR2_CD,'-99') = isnull(tmp_gp.RPTCURR2_CD,'-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE1,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE1,'-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE2,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE2,'-99')
                    AND isnull(tmp_ep.ORIGN_BRKR_CD,'-99') = isnull(tmp_gp.ORIGN_BRKR_CD,'-99')
                    AND tmp_ep.TransactionREVCD = tmp_GP.TransactionREVCD
					AND tmp_gp.AccountingPeriodDate = pp.AccountingPeriodDate

        SET @v_rows_processed = ROWCOUNT_BIG()

        /******************************************************************
        Add premium data to aw_edw.legacy.websure_premiums from aw_edw.legacy.websure_gross_premiums table
        where no earnings data exists in the aw_edw.dbo.websure_earned_premiums table for the accounting period
        ********************************************************************/

		INSERT INTO aw_edw.legacy.websure_premiums_sap
				   ([Policy Number]
				   ,[AccountingPeriod]
				   ,[NullHandler]
				   ,[Accounting Period Date]
				   ,[OriginalCurrencyCode]
				   ,[TransactionBranchCode]
				   ,[TransactionBranchName]
				   ,[TransactionBranchGroup]
				   ,[ParticipantCode]
				   ,[ParticipantName]
				   ,[CededPolicyNumber]
				   ,[PolicySectionDetailCode]
				   ,[TransactionASLOB]
				   ,[AssumedDirectFlag]
				   ,[RiskLocationState]
				   ,[RiskLocationStateCode]
				   ,[RiskLocationCountry]
				   ,[TransactionInsurerCode]
				   ,[TransactionInsurerName]
				   ,[Earned Premium (USD)]
				   ,[Earned Ceded Premium (USD)]
				   ,[Earned Premium Plus Earned Ceded (USD)]
				   ,[Earned Premium (Original)]
				   ,[Earned Ceded Premium (Original)]
				   ,[Earned Acquisition Cost (USD)]
				   ,[Earned Ceded Acquisition Cost (USD)]
				   ,[Earned Acquisition Cost (Original)]
				   ,[Earned Ceded Acquisition Cost (Original)]
				   ,[Premium (USD)]
				   ,[Ceded Premium (USD)]
				   ,[PremiumPlusCeded]
				   ,[Net Premium (USD)]
				   ,[Ceded Net Premium (USD)]
				   ,[Ceding Commission (USD)]
				   ,[Brokerage (USD)]
				   ,[Ceded Brokerage (USD)]
				   ,[Commission (USD)]
				   ,[Ceded Commission (USD)]
				   ,[Acquisition Cost (USD)]
				   ,[Ceded Acquisition Cost (USD)]
				   ,[Premium (Original)]
				   ,[Commission (Original)]
				   ,[Acquisition Cost (Original)]
				   ,[AWAC RI Override (USD)]
				   ,[Ceded AWAC RI Override (USD)]
				   ,[Ceded Tax (USD)]
				   ,[Ceded Premium Tax Deduction (USD)]
				   ,[Ceded Premium (Original)]
				   ,[Ceded Net Premium (Original)]
				   ,[Ceded Acquisition Cost (Original)]
				   ,[Ceding Commission (Original)]
				   ,[AdjAccountPeriod]
				   ,[ICP]
				   ,[ICP_FLAG]
				   ,[RIPolicySectionDetailCode]
				   ,[TransactionAssuredCode]
				   ,[TransactionAssuredName]
				   ,[RIPolicySectionName]
				   ,[TransactionICPFlag]
				   ,[TransactionICP]
				   ,[TransactionLOBCode]
				   ,[TransactionLOBName]
				   ,[TransactionProdDeptCode]
				   ,[TransactionProdDeptName]
				   ,[solvency_II_regulatory_key]
				   ,[SUBJECTPREMIUM]
				   ,[SUBJECTPREMIUM_ORIG]
				   ,[MBU]
				   ,[L01]
				   ,[L02]
				   ,[L03]
				   ,[L04]
				   ,[L05]
				   ,[L06]
				   ,[L07]
				   ,[L08]
				   ,[L09]
				   ,[L10]
				   ,[GD1]
				   ,[GD8]
				   ,[RPTCURR1_CD]
				   ,[RPTCURR1]
				   ,[RPTCURR2_CD]
				   ,[RPTCURR2]
				   ,[EarnedPremRPTCURR1]
				   ,[EarnedAcquisitionCostRPTCURR1]
				   ,[EarnedCededPremRPTCURR1]
				   ,[EarnedCededAcquisitionCostRPTCURR1]
				   ,[EarnedPremRPTCURR2]
				   ,[EarnedAcquisitionCostRPTCURR2]
				   ,[EarnedCededPremRPTCURR2]
				   ,[EarnedCededAcquisitionCostRPTCURR2]
				   ,[BROKERAGE]
				   ,[AWAC_RI_OVERRIDE]
				   ,REINSDESIGNATIONCODE1
				   ,REINSDESIGNATIONCODE2
				   ,ORIGN_BRKR_CD
				   ,TransactionREVCD
                   ,CreatedDate
				   )

        SELECT  TMP_GP.PolicyNumber ,
                TMP_GP.AccountPeriod ,
                'XXXX' AS NullHandler ,
                RIGHT(TMP_GP.AccountPeriod, 2) + '/01/' + LEFT(TMP_GP.AccountPeriod, 4) AS [Accounting Period Date] ,
                TMP_GP.OriginalCurrencyCode ,
                TMP_GP.TransactionBranchCode ,
                TMP_GP.TransactionBranchName ,
                TMP_GP.TransactionBranchGroup ,
                TMP_GP.ParticipantCode ,
                TMP_GP.ParticipantName ,
                TMP_GP.CededPolicyNumber ,
                TMP_GP.PolicySectionDetailCode ,
                TMP_GP.TRANSACTION_ASLOB_NAME ,
                TMP_GP.AssumedDirectFlag ,
                TMP_GP.RiskLocationState ,
                TMP_GP.RiskLocationStateCode ,
                TMP_GP.RiskLocationCountry ,
                TMP_GP.TransactionInsurerCode ,
                TMP_GP.TransactionInsurerName ,

                0 AS [Earned Premium (USD)] ,
                0 AS [Earned Ceded Premium (USD)] ,
                0 AS [Earned Premium Plus Earned Ceded (USD)] ,
                0 AS [Earned Premium (Original)] ,
                0 AS [Earned Ceded Premium (Original)] ,
                0 AS [Earned Acquisition Cost (USD)] ,
                0 AS [Earned Ceded Acquisition Cost (USD)] ,
                0 AS [Earned Acquisition Cost (Original)] ,
                0 AS [Earned Ceded Acquisition Cost (Original)] ,

                ISNULL(TMP_GP.C2,0) AS [Premium (USD)] ,
                ISNULL(TMP_GP.C4,0) AS [Ceded Premium (USD)] ,
                ISNULL(TMP_GP.C5,0) AS PremiumPlusCeded ,
                ISNULL(TMP_GP.C6,0) AS [Net Premium (USD)] ,
                ISNULL(TMP_GP.C7,0) AS [Ceded Net Premium (USD)] ,
                ISNULL(TMP_GP.C8,0) AS [Ceding Commission (USD)] ,
                ISNULL(TMP_GP.C9,0) AS [Brokerage (USD)] ,
                ISNULL(TMP_GP.C10,0) AS [Ceded Brokerage (USD)] ,
                ISNULL(TMP_GP.C11,0) AS [Commission (USD)] ,
                ISNULL(TMP_GP.C12,0) AS [Ceded Commission (USD)] ,
                ISNULL(TMP_GP.C13,0) AS [Acquisition Cost (USD)] ,
                ISNULL(TMP_GP.C14,0) AS [Ceded Acquisition Cost (USD)] ,
                ISNULL(TMP_GP.C15,0) AS [Premium (Original)] ,
                ISNULL(TMP_GP.C16,0)  AS [Commission (Original)] ,
                ISNULL(TMP_GP.C17,0) AS [Acquisition Cost (Original)] ,
                ISNULL(TMP_GP.AWAC_RI_OVERRIDE_USD,0) AS [AWAC RI Override (USD)] ,
                ISNULL(TMP_GP.CEDED_AWAC_RI_OVERRRIDE_USD,0) AS [Ceded AWAC RI Override (USD)] ,
                ISNULL(TMP_GP.CEDED_TAX_USD,0) AS [Ceded Tax (USD)] ,
                ISNULL(TMP_GP.CEDED_PREM_TAX_DED_USD,0) AS [Ceded Premium Tax Deduction (USD)] ,
                ISNULL(TMP_GP.CEDED_PREM_ORIG,0) AS [Ceded Premium (Original)] ,
                ISNULL(TMP_GP.CEDED_NET_PREM_ORIG,0) AS [Ceded Net Premium (Original)] ,
                ISNULL(TMP_GP.CEDED_ACQUISITION_COST_ORIG,0) AS [Ceded Acquisition Cost (Original)] ,
                ISNULL(TMP_GP.CEDING_COMMISSION_ORIG,0) AS [Ceding Commission (Original)] ,

                TMP_GP.AdjAccountPeriod ,
                TMP_GP.ICP ,
                TMP_GP.ICP_FLAG ,

                TMP_GP.RIPolicySectionDetailCode ,
                TMP_GP.TransactionAssuredCode ,
                TMP_GP.TransactionAssuredName ,
                TMP_GP.RIPolicySectionName ,
                TMP_GP.TransactionICPFlag ,
                TMP_GP.TransactionICP ,
                TMP_GP.TransactionLOBCode ,
                TMP_GP.TransactionLOBName ,
                TMP_GP.TransactionProdDeptCode ,
                TMP_GP.TransactionProdDeptName ,
                TMP_GP.solvency_II_regulatory_key ,
                ISNULL(TMP_GP.SUBJECTPREMIUM_USD,0) AS SUBJECTPREMIUM ,
                ISNULL(TMP_GP.SUBJECTPREMIUM,0) AS SUBJECTPREMIUM_ORIG ,

                tmp_GP.MBU,
                tmp_GP.L01,
                tmp_GP.L02,
                tmp_GP.L03,
                tmp_GP.L04,
                tmp_GP.L05,
                tmp_GP.L06,
                tmp_GP.L07,
                tmp_GP.L08,
                tmp_GP.L09,
                tmp_GP.L10,
                tmp_GP.GD1,
                tmp_GP.GD8,
                tmp_GP.RPTCURR1_CD,
                ISNULL(tmp_GP.RPTCURR1,0) AS RPTCURR1 ,
                tmp_GP.RPTCURR2_CD,
                ISNULL(tmp_GP.RPTCURR2,0) AS RPTCURR2 ,
                0 AS EarnedPremRPTCURR1 ,
                0 AS EarnedAcquisitionCostRPTCURR1 ,
                0 AS EarnedCededPremRPTCURR1 ,
                0 AS EarnedCededAcquisitionCostRPTCURR1 ,
                0 AS EarnedPremRPTCURR2 ,
                0 AS EarnedAcquisitionCostRPTCURR2 ,
                0 AS EarnedCededPremRPTCURR2 ,
                0 AS EarnedCededAcquisitionCostRPTCURR2 ,
                ISNULL(tmp_GP.BROKERAGE, 0) AS BROKERAGE,
                ISNULL(tmp_GP.AWAC_RI_OVERRIDE, 0) AS AWAC_RI_OVERRIDE,
                tmp_GP.REINSDESIGNATIONCODE1,
                tmp_GP.REINSDESIGNATIONCODE2,
                tmp_GP.ORIGN_BRKR_CD,
                tmp_GP.TransactionREVCD
                ,CreatedDate = prm.ProcessingDate

        FROM    AW_EDW.legacy.websure_gross_premiums_sap tmp_GP
        CROSS JOIN #Parameters prm
        INNER JOIN #ProcessPeriod pp
            ON pp.AccountingPeriodDate = tmp_gp.AccountingPeriodDate
			AND (pp.IncludeCeded = tmp_gp.IsCeded
				OR pp.IncludeGross = tmp_gp.IsGross)

                LEFT OUTER JOIN aw_edw.legacy.websure_earned_premiums_sap tmp_ep

                     ON tmp_ep.PolicySectionDetailCode = tmp_GP.PolicySectionDetailCode
                    AND tmp_ep.RIPolicySectionDetailCode = tmp_GP.RIPolicySectionDetailCode
                    AND tmp_ep.PolicyNumber = tmp_GP.PolicyNumber
                    AND tmp_ep.ParticipantCode = tmp_GP.ParticipantCode
                    AND tmp_ep.OriginalCurrencyCode = tmp_GP.OriginalCurrencyCode
                    AND tmp_ep.TransactionASLOB = tmp_GP.TRANSACTION_ASLOB_NAME
                    AND tmp_ep.TransactionBranchCode = tmp_GP.TransactionBranchCode
                    AND tmp_ep.TransactionInsurerCode = tmp_GP.TransactionInsurerCode
                    AND tmp_ep.TransactionAssuredCode = tmp_GP.TransactionAssuredCode
                    AND tmp_ep.TransactionLOBCode = tmp_GP.TransactionLOBCode
                    AND tmp_ep.TransactionICPFlag = tmp_GP.TransactionICPFlag
                    AND tmp_ep.TransactionICP = tmp_GP.TransactionICP
                    AND tmp_ep.TransactionProdDeptCode = tmp_GP.TransactionProdDeptCode
                    AND tmp_ep.solvency_II_regulatory_key = tmp_GP.solvency_II_regulatory_key
                    AND tmp_ep.AccountingPeriod = tmp_GP.AccountPeriod
                    AND tmp_ep.AdjAccountPeriod = tmp_GP.AdjAccountPeriod
                    AND isnull(tmp_ep.MBU,'-99') = isnull(tmp_gp.MBU,'-99')
                    AND isnull(tmp_ep.L01,'-99') = isnull(tmp_gp.L01,'-99')
                    AND isnull(tmp_ep.L02,'-99') = isnull(tmp_gp.L02,'-99')
                    AND isnull(tmp_ep.L03,'-99') = isnull(tmp_gp.L03,'-99')
                    AND isnull(tmp_ep.L04,'-99') = isnull(tmp_gp.L04,'-99')
                    AND isnull(tmp_ep.L05,'-99') = isnull(tmp_gp.L05,'-99')
                    AND isnull(tmp_ep.L06,'-99') = isnull(tmp_gp.L06,'-99')
                    AND isnull(tmp_ep.L07,'-99') = isnull(tmp_gp.L07,'-99')
                    AND isnull(tmp_ep.L08,'-99') = isnull(tmp_gp.L08,'-99')
                    AND isnull(tmp_ep.L09,'-99') = isnull(tmp_gp.L09,'-99')
                    AND isnull(tmp_ep.L10,'-99') = isnull(tmp_gp.L10,'-99')
                    AND isnull(tmp_ep.GD1,'-99') = isnull(tmp_gp.GD1,'-99')
                    AND isnull(tmp_ep.GD8,'-99') = isnull(tmp_gp.GD8,'-99')
                    AND isnull(tmp_ep.RPTCURR1_CD,'-99') = isnull(tmp_gp.RPTCURR1_CD,'-99')
                    AND isnull(tmp_ep.RPTCURR2_CD,'-99') = isnull(tmp_gp.RPTCURR2_CD,'-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE1,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE1,'-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE2,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE2,'-99')
                    AND isnull(tmp_ep.ORIGN_BRKR_CD,'-99') = isnull(tmp_gp.ORIGN_BRKR_CD,'-99')
                    AND tmp_ep.TransactionREVCD = tmp_GP.TransactionREVCD
					AND tmp_ep.AccountingDate = pp.AccountingPeriodDate

        WHERE tmp_ep.PolicySectionDetailCode is null

        SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()


        /******************************************************************
        Update for multiple rept curr exchange rates in the same accounting period
        ********************************************************************/

		select distinct tom.PolicyNumber
        INTO    #tmp_ggp_policies
		from (
				SELECT
					  PolicySectionDetailCode,
					  RIPolicySectionDetailCode,
					  PolicyNumber,
					  ParticipantCode,
					  OriginalCurrencyCode,
					  TRANSACTION_ASLOB_NAME,
					  TransactionBranchCode,
					  TransactionInsurerCode,
					  TransactionAssuredCode,
					  TransactionLOBCode,
					  TransactionICPFlag,
					  TransactionICP,
					  TransactionProdDeptCode,
					  solvency_II_regulatory_key,
					  AccountPeriod,
					  AdjAccountPeriod,
					  MBU,
					  L01,
					  L02,
					  L03,
					  L04,
					  L05,
					  L06,
					  L07,
					  L08,
					  L09,
					  L10,
					  GD1,
					  GD8,
					  RPTCURR1_CD,
					  RPTCURR2_CD,
					  REINSDESIGNATIONCODE1,
					  REINSDESIGNATIONCODE2,
					  ORIGN_BRKR_CD,
					  TransactionREVCD,
					  count(*) as totrecs
				  FROM AW_EDW.legacy.websure_gross_premiums_sap ggps
					INNER JOIN #ProcessPeriod pp
						ON pp.AccountingPeriodDate = ggps.AccountingPeriodDate
						AND (pp.IncludeCeded = ggps.IsCeded
							OR pp.IncludeGross = ggps.IsGross)
				  group by PolicySectionDetailCode,
					  RIPolicySectionDetailCode,
					  PolicyNumber,
					  ParticipantCode,
					  OriginalCurrencyCode,
					  TRANSACTION_ASLOB_NAME,
					  TransactionBranchCode,
					  TransactionInsurerCode,
					  TransactionAssuredCode,
					  TransactionLOBCode,
					  TransactionICPFlag,
					  TransactionICP,
					  TransactionProdDeptCode,
					  solvency_II_regulatory_key,
					  AccountPeriod,
					  AdjAccountPeriod,
					  MBU,
					  L01,
					  L02,
					  L03,
					  L04,
					  L05,
					  L06,
					  L07,
					  L08,
					  L09,
					  L10,
					  GD1,
					  GD8,
					  RPTCURR1_CD,
					  RPTCURR2_CD,
					  REINSDESIGNATIONCODE1,
					  REINSDESIGNATIONCODE2,
					  ORIGN_BRKR_CD,
					  TransactionREVCD
				having count(*) > 1) tom

		DELETE gps
		FROM aw_edw.legacy.websure_premiums_sap gps
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = gps.[Accounting Period Date]
			AND (pp.IncludeCeded = gps.IsCeded
				OR pp.IncludeGross = gps.IsGross)
		INNER JOIN #tmp_ggp_policies tgp
			ON tgp.PolicyNumber = gps.[Policy Number]

		INSERT INTO aw_edw.legacy.websure_premiums_sap
				   ([Policy Number]
				   ,[AccountingPeriod]
				   ,[NullHandler]
				   ,[Accounting Period Date]
				   ,[OriginalCurrencyCode]
				   ,[TransactionBranchCode]
				   ,[TransactionBranchName]
				   ,[TransactionBranchGroup]
				   ,[ParticipantCode]
				   ,[ParticipantName]
				   ,[CededPolicyNumber]
				   ,[PolicySectionDetailCode]
				   ,[TransactionASLOB]
				   ,[AssumedDirectFlag]
				   ,[RiskLocationState]
				   ,[RiskLocationStateCode]
				   ,[RiskLocationCountry]
				   ,[TransactionInsurerCode]
				   ,[TransactionInsurerName]
				   ,[Earned Premium (USD)]
				   ,[Earned Ceded Premium (USD)]
				   ,[Earned Premium Plus Earned Ceded (USD)]
				   ,[Earned Premium (Original)]
				   ,[Earned Ceded Premium (Original)]
				   ,[Earned Acquisition Cost (USD)]
				   ,[Earned Ceded Acquisition Cost (USD)]
				   ,[Earned Acquisition Cost (Original)]
				   ,[Earned Ceded Acquisition Cost (Original)]
				   ,[Premium (USD)]
				   ,[Ceded Premium (USD)]
				   ,[PremiumPlusCeded]
				   ,[Net Premium (USD)]
				   ,[Ceded Net Premium (USD)]
				   ,[Ceding Commission (USD)]
				   ,[Brokerage (USD)]
				   ,[Ceded Brokerage (USD)]
				   ,[Commission (USD)]
				   ,[Ceded Commission (USD)]
				   ,[Acquisition Cost (USD)]
				   ,[Ceded Acquisition Cost (USD)]
				   ,[Premium (Original)]
				   ,[Commission (Original)]
				   ,[Acquisition Cost (Original)]
				   ,[AWAC RI Override (USD)]
				   ,[Ceded AWAC RI Override (USD)]
				   ,[Ceded Tax (USD)]
				   ,[Ceded Premium Tax Deduction (USD)]
				   ,[Ceded Premium (Original)]
				   ,[Ceded Net Premium (Original)]
				   ,[Ceded Acquisition Cost (Original)]
				   ,[Ceding Commission (Original)]
				   ,[AdjAccountPeriod]
				   ,[ICP]
				   ,[ICP_FLAG]
				   ,[RIPolicySectionDetailCode]
				   ,[TransactionAssuredCode]
				   ,[TransactionAssuredName]
				   ,[RIPolicySectionName]
				   ,[TransactionICPFlag]
				   ,[TransactionICP]
				   ,[TransactionLOBCode]
				   ,[TransactionLOBName]
				   ,[TransactionProdDeptCode]
				   ,[TransactionProdDeptName]
				   ,[solvency_II_regulatory_key]
				   ,[SUBJECTPREMIUM]
				   ,[SUBJECTPREMIUM_ORIG]
				   ,[MBU]
				   ,[L01]
				   ,[L02]
				   ,[L03]
				   ,[L04]
				   ,[L05]
				   ,[L06]
				   ,[L07]
				   ,[L08]
				   ,[L09]
				   ,[L10]
				   ,[GD1]
				   ,[GD8]
				   ,[RPTCURR1_CD]
				   ,[RPTCURR1]
				   ,[RPTCURR2_CD]
				   ,[RPTCURR2]
				   ,[EarnedPremRPTCURR1]
				   ,[EarnedAcquisitionCostRPTCURR1]
				   ,[EarnedCededPremRPTCURR1]
				   ,[EarnedCededAcquisitionCostRPTCURR1]
				   ,[EarnedPremRPTCURR2]
				   ,[EarnedAcquisitionCostRPTCURR2]
				   ,[EarnedCededPremRPTCURR2]
				   ,[EarnedCededAcquisitionCostRPTCURR2]
				   ,[BROKERAGE]
				   ,[AWAC_RI_OVERRIDE]
				   ,REINSDESIGNATIONCODE1
				   ,REINSDESIGNATIONCODE2
				   ,ORIGN_BRKR_CD
				   ,TransactionREVCD
				   ,CreatedDate
				   )

        SELECT
                ggps.PolicyNumber AS [Policy Number] ,
                AccountPeriod AS AccountingPeriod ,
                'XXXX' AS NullHandler ,
                RIGHT(AccountPeriod, 2) + '/01/' + LEFT(AccountPeriod, 4) AS [Accounting Period Date] ,
                OriginalCurrencyCode ,
                TransactionBranchCode ,
                TransactionBranchName ,
                TransactionBranchGroup ,
                ParticipantCode ,
                ParticipantName ,
                CededPolicyNumber ,
                PolicySectionDetailCode ,
                TRANSACTION_ASLOB_NAME ,
                AssumedDirectFlag ,
                RiskLocationState ,
                RiskLocationStateCode ,
                RiskLocationCountry ,
                TransactionInsurerCode ,
                TransactionInsurerName ,

                0 AS [Earned Premium (USD)] ,
                0 AS [Earned Ceded Premium (USD)] ,
                0 AS [Earned Premium Plus Earned Ceded (USD)] ,
                0 AS [Earned Premium (Original)] ,
                0 AS [Earned Ceded Premium (Original)] ,
                0 AS [Earned Acquisition Cost (USD)] ,
                0 AS [Earned Ceded Acquisition Cost (USD)] ,
                0 AS [Earned Acquisition Cost (Original)] ,
                0 AS [Earned Ceded Acquisition Cost (Original)] ,

                ISNULL(C2,0) AS [Premium (USD)] ,
                ISNULL(C4,0) AS [Ceded Premium (USD)] ,
                ISNULL(C5,0) AS PremiumPlusCeded ,
                ISNULL(C6,0) AS [Net Premium (USD)] ,
                ISNULL(C7,0) AS [Ceded Net Premium (USD)] ,
                ISNULL(C8,0) AS [Ceding Commission (USD)] ,
                ISNULL(C9,0) AS [Brokerage (USD)] ,
                ISNULL(C10,0) AS [Ceded Brokerage (USD)] ,
                ISNULL(C11,0) AS [Commission (USD)] ,
                ISNULL(C12,0) AS [Ceded Commission (USD)] ,
                ISNULL(C13,0) AS [Acquisition Cost (USD)] ,
                ISNULL(C14,0) AS [Ceded Acquisition Cost (USD)] ,
                ISNULL(C15,0) AS [Premium (Original)] ,
                ISNULL(C16,0)  AS [Commission (Original)] ,
                ISNULL(C17,0) AS [Acquisition Cost (Original)] ,
                ISNULL(AWAC_RI_OVERRIDE_USD,0) AS [AWAC RI Override (USD)] ,
                ISNULL(CEDED_AWAC_RI_OVERRRIDE_USD,0) AS [Ceded AWAC RI Override (USD)] ,
                ISNULL(CEDED_TAX_USD,0) AS [Ceded Tax (USD)] ,
                ISNULL(CEDED_PREM_TAX_DED_USD,0) AS [Ceded Premium Tax Deduction (USD)] ,
                ISNULL(CEDED_PREM_ORIG,0) AS [Ceded Premium (Original)] ,
                ISNULL(CEDED_NET_PREM_ORIG,0) AS [Ceded Net Premium (Original)] ,
                ISNULL(CEDED_ACQUISITION_COST_ORIG,0) AS [Ceded Acquisition Cost (Original)] ,
                ISNULL(CEDING_COMMISSION_ORIG,0) AS [Ceding Commission (Original)] ,

                AdjAccountPeriod ,
                ICP ,
                ICP_FLAG ,

                RIPolicySectionDetailCode ,
                TransactionAssuredCode ,
                TransactionAssuredName ,
                RIPolicySectionName ,
                TransactionICPFlag ,
                TransactionICP ,
                TransactionLOBCode ,
                TransactionLOBName ,
                TransactionProdDeptCode ,
                TransactionProdDeptName ,
                solvency_II_regulatory_key ,
                ISNULL(SUBJECTPREMIUM_USD,0) AS SUBJECTPREMIUM ,
                ISNULL(SUBJECTPREMIUM,0) AS SUBJECTPREMIUM_ORIG ,

                MBU ,
                L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                GD1 ,
                GD8 ,
                RPTCURR1_CD ,
                ISNULL(RPTCURR1,0) AS RPTCURR1 ,
                RPTCURR2_CD ,
                ISNULL(RPTCURR2,0) AS RPTCURR2 ,
                0 AS EarnedPremRPTCURR1 ,
                0 AS EarnedAcquisitionCostRPTCURR1 ,
                0 AS EarnedCededPremRPTCURR1 ,
                0 AS EarnedCededAcquisitionCostRPTCURR1 ,
                0 AS EarnedPremRPTCURR2 ,
                0 AS EarnedAcquisitionCostRPTCURR2 ,
                0 AS EarnedCededPremRPTCURR2 ,
                0 AS EarnedCededAcquisitionCostRPTCURR2 ,
                ISNULL(BROKERAGE, 0) AS BROKERAGE,
                ISNULL(AWAC_RI_OVERRIDE, 0) AS AWAC_RI_OVERRIDE,
                REINSDESIGNATIONCODE1,
                REINSDESIGNATIONCODE2,
                ORIGN_BRKR_CD,
                TransactionREVCD
				,CreatedDate = prm.ProcessingDate

        FROM aw_edw.legacy.websure_gross_premiums_sap ggps
		CROSS JOIN #Parameters prm
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = ggps.AccountingPeriodDate
			AND (pp.IncludeCeded = ggps.IsCeded
				OR pp.IncludeGross = ggps.IsGross)
		INNER JOIN #tmp_ggp_policies tgp
			ON tgp.PolicyNumber = ggps.PolicyNumber

		INSERT INTO aw_edw.legacy.websure_premiums_sap
				   ([Policy Number]
				   ,[AccountingPeriod]
				   ,[NullHandler]
				   ,[Accounting Period Date]
				   ,[OriginalCurrencyCode]
				   ,[TransactionBranchCode]
				   ,[TransactionBranchName]
				   ,[TransactionBranchGroup]
				   ,[ParticipantCode]
				   ,[ParticipantName]
				   ,[CededPolicyNumber]
				   ,[PolicySectionDetailCode]
				   ,[TransactionASLOB]
				   ,[AssumedDirectFlag]
				   ,[RiskLocationState]
				   ,[RiskLocationStateCode]
				   ,[RiskLocationCountry]
				   ,[TransactionInsurerCode]
				   ,[TransactionInsurerName]
				   ,[Earned Premium (USD)]
				   ,[Earned Ceded Premium (USD)]
				   ,[Earned Premium Plus Earned Ceded (USD)]
				   ,[Earned Premium (Original)]
				   ,[Earned Ceded Premium (Original)]
				   ,[Earned Acquisition Cost (USD)]
				   ,[Earned Ceded Acquisition Cost (USD)]
				   ,[Earned Acquisition Cost (Original)]
				   ,[Earned Ceded Acquisition Cost (Original)]
				   ,[Premium (USD)]
				   ,[Ceded Premium (USD)]
				   ,[PremiumPlusCeded]
				   ,[Net Premium (USD)]
				   ,[Ceded Net Premium (USD)]
				   ,[Ceding Commission (USD)]
				   ,[Brokerage (USD)]
				   ,[Ceded Brokerage (USD)]
				   ,[Commission (USD)]
				   ,[Ceded Commission (USD)]
				   ,[Acquisition Cost (USD)]
				   ,[Ceded Acquisition Cost (USD)]
				   ,[Premium (Original)]
				   ,[Commission (Original)]
				   ,[Acquisition Cost (Original)]
				   ,[AWAC RI Override (USD)]
				   ,[Ceded AWAC RI Override (USD)]
				   ,[Ceded Tax (USD)]
				   ,[Ceded Premium Tax Deduction (USD)]
				   ,[Ceded Premium (Original)]
				   ,[Ceded Net Premium (Original)]
				   ,[Ceded Acquisition Cost (Original)]
				   ,[Ceding Commission (Original)]
				   ,[AdjAccountPeriod]
				   ,[RIPolicySectionDetailCode]
				   ,[TransactionAssuredCode]
				   ,[TransactionAssuredName]
				   ,[RIPolicySectionName]
				   ,[TransactionICPFlag]
				   ,[TransactionICP]
				   ,[TransactionLOBCode]
				   ,[TransactionLOBName]
				   ,[TransactionProdDeptCode]
				   ,[TransactionProdDeptName]
				   ,[solvency_II_regulatory_key]
				   ,[SUBJECTPREMIUM]
				   ,[SUBJECTPREMIUM_ORIG]
				   ,[MBU]
				   ,[L01]
				   ,[L02]
				   ,[L03]
				   ,[L04]
				   ,[L05]
				   ,[L06]
				   ,[L07]
				   ,[L08]
				   ,[L09]
				   ,[L10]
				   ,[GD1]
				   ,[GD8]
				   ,[RPTCURR1_CD]
				   ,[RPTCURR1]
				   ,[RPTCURR2_CD]
				   ,[RPTCURR2]
				   ,[EarnedPremRPTCURR1]
				   ,[EarnedAcquisitionCostRPTCURR1]
				   ,[EarnedCededPremRPTCURR1]
				   ,[EarnedCededAcquisitionCostRPTCURR1]
				   ,[EarnedPremRPTCURR2]
				   ,[EarnedAcquisitionCostRPTCURR2]
				   ,[EarnedCededPremRPTCURR2]
				   ,[EarnedCededAcquisitionCostRPTCURR2]
				   ,[BROKERAGE]
				   ,[AWAC_RI_OVERRIDE]
				   ,REINSDESIGNATIONCODE1
				   ,REINSDESIGNATIONCODE2
				   ,ORIGN_BRKR_CD
				   ,TransactionREVCD
				   ,CreatedDate
				)

        SELECT
                geps.PolicyNumber AS [Policy Number] ,
                geps.AccountingPeriod ,
                geps.AccountingPeriod AS NullHandler ,
                AccountingDate AS [Accounting Period Date] ,
                OriginalCurrencyCode ,
                TransactionBranchCode ,
                TransactionBranchName ,
                TransactionBranchGroup ,
                ParticipantCode ,
                ParticipantName ,
                CededPolicyNumber ,
                PolicySectionDetailCode ,
                TransactionASLOB ,
                AssumedDirectFlag ,
                RiskLocationState ,
                RiskLocationStateCode ,
                RiskLocationCountry ,
                TransactionInsurerCode ,
                TransactionInsurerName ,

                ISNULL(EarnedPremUSD,0) AS [Earned Premium (USD)] ,
                ISNULL(EarnedCededPremUSD,0) AS [Earned Ceded Premium (USD)] ,
                ISNULL(EarnedPremUSD,0) + ISNULL(EarnedCededPremUSD,0) AS [Earned Premium Plus Earned Ceded (USD)] ,
                ISNULL(EarnedPremOrig,0) AS [Earned Premium (Original)] ,
                ISNULL(EarnedCededPremOrig,0) AS [Earned Ceded Premium (Original)] ,
                ISNULL(EarnedAcquisitionCostUSD,0) AS [Earned Acquisition Cost (USD)] ,
                ISNULL(EarnedCededAcquisitionCostUSD,0) AS [Earned Ceded Acquisition Cost (USD)] ,
                ISNULL(EarnedAcquisitionCostOrig,0) AS [Earned Acquisition Cost (Original)] ,
                ISNULL(EarnedCededAcquisitionCostOrig,0) AS [Earned Ceded Acquisition Cost (Original)] ,

                0 AS [Premium (USD)] ,
                0 AS [Ceded Premium (USD)] ,
                0 AS PremiumPlusCeded ,
                0 AS [Net Premium (USD)] ,
                0 AS [Ceded Net Premium (USD)] ,
                0 AS [Ceding Commission (USD)] ,
                0 AS [Brokerage (USD)] ,
                0 AS [Ceded Brokerage (USD)] ,
                0 AS [Commission (USD)] ,
                0 AS [Ceded Commission (USD)] ,
                0 AS [Acquisition Cost (USD)] ,
                0 AS [Ceded Acquisition Cost (USD)] ,
                0 AS [Premium (Original)] ,
                0 AS [Commission (Original)] ,
                0 AS [Acquisition Cost (Original)] ,
                0 AS [AWAC RI Override (USD)] ,
                0 AS [Ceded AWAC RI Override (USD)] ,
                0 AS [Ceded Tax (USD)] ,
                0 AS [Ceded Premium Tax Deduction (USD)] ,
                0 AS [Ceded Premium (Original)] ,
                0 AS [Ceded Net Premium (Original)] ,
                0 AS [Ceded Acquisition Cost (Original)] ,
                0 AS [Ceding Commission (Original)] ,

                AdjAccountPeriod ,
                RIPolicySectionDetailCode ,
                TransactionAssuredCode ,
                TransactionAssuredName ,
                RIPolicySectionName ,
                TransactionICPFlag ,
                TransactionICP ,
                TransactionLOBCode ,
                TransactionLOBName ,
                TransactionProdDeptCode ,
                TransactionProdDeptName ,
                solvency_II_regulatory_key ,
                0 AS SUBJECTPREMIUM ,
                0 AS SUBJECTPREMIUM_ORIG ,

                MBU ,
                L01 ,
                L02 ,
                L03 ,
                L04 ,
                L05 ,
                L06 ,
                L07 ,
                L08 ,
                L09 ,
                L10 ,
                GD1 ,
                GD8 ,
                RPTCURR1_CD ,
                0 AS RPTCURR1 ,
                RPTCURR2_CD ,
                0 AS RPTCURR2 ,
                ISNULL(EarnedPremRPTCURR1,0) AS EarnedPremRPTCURR1 ,
                ISNULL(EarnedAcquisitionCostRPTCURR1,0) AS EarnedAcquisitionCostRPTCURR1 ,
                ISNULL(EarnedCededPremRPTCURR1,0) AS EarnedCededPremRPTCURR1 ,
                ISNULL(EarnedCededAcquisitionCostRPTCURR1,0) AS EarnedCededAcquisitionCostRPTCURR1 ,
                ISNULL(EarnedPremRPTCURR2,0) AS EarnedPremRPTCURR2 ,
                ISNULL(EarnedAcquisitionCostRPTCURR2,0) AS EarnedAcquisitionCostRPTCURR2 ,
                ISNULL(EarnedCededPremRPTCURR2,0) AS EarnedCededPremRPTCURR2 ,
                ISNULL(EarnedCededAcquisitionCostRPTCURR2,0) AS EarnedCededAcquisitionCostRPTCURR2,
                0 AS BROKERAGE,
                0 AS AWAC_RI_OVERRIDE,
                REINSDESIGNATIONCODE1,
                REINSDESIGNATIONCODE2,
                ORIGN_BRKR_CD,
                TransactionREVCD
				,CreatedDate = prm.ProcessingDate

        FROM aw_edw.legacy.websure_earned_premiums_sap geps
		CROSS JOIN #Parameters prm
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = geps.AccountingDate
			AND (pp.IncludeCeded = geps.IsCeded
				OR pp.IncludeGross = geps.IsGross)
		INNER JOIN #tmp_ggp_policies tgp
			ON tgp.PolicyNumber = geps.PolicyNumber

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
