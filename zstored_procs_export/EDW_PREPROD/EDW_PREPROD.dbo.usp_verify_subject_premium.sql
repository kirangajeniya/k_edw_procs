-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_verify_subject_premium


CREATE PROCEDURE dbo.usp_verify_subject_premium
	@Period VARCHAR(10)
AS 

/*
 *	Name:			dbo.usp_verify_subject_premium
 *	Author:			Tom Pickrell
 *	Date:			2013-08-26
 *	Description:	
 *	Revision:		2013-12-19 - Add code for Allied Worldwide allocations		
 *	         		2014-08-20 - Add code for 2014 global casualty treaty
 *	         		2014-10-09 - Update code for 2014 global casualty treaty and open box policies
 *	         		2014-12-01 - Update code for 2013 environmental polcies to use the 2014 glbcs allocation routine
 *	         		2015-04-28 - Update code for 2015 and beyond global casualty treaty to not attach environmental polcies
 *	         		2015-06-26 - Update code for 2015 PL QS, PL XOL and Healthcare treaties
 *	         		2015-10-15 - Update code for Prop XOL Country Club allocation
 *	         		2015-11-24 - Update code lob codes C4AL,C4EL & C4PI
 *	         		2016-03-28 - Update code for 2015 glbcs treaty to attach environmental policies effective 7/1/15 and beyond 
 *	         		2017-02-02 - Update code to ignore 4 audit numbers that premium totals to $0 and would fail as policy does not have a limit
 *	         		2017-06-21 - Filter reins_trx_cursor cursor for TREATY_TYPE <> 'NA Property XOL'
 *	         		2018-04-19 - Update code for 2017 Global PL QS treaty
 *	         		2018-06-22 - Update code for websure and 2017 Global Casualty treaty
 *	         		2018-07-16 - Add code for 2018 Medical Variable QS treaty
 *	         		2019-12-26 - Add code for 2019 PL XOL treaty
 *	         		2020-03-13 - Add codes 'RD109','RD110','RD111'
 *	         		2021-02-25 - Set @v_policy_retention = 0 when @AGG_LIAB_RETENTION = '-9999'
 *	         		2021-04-01 - Don't verify child policies for binders P09720L16B,'P09720L17B & P09720L18B, as these were corrected using Aorta data
 *	         		2021-05-30 - Add code for AWW standalone policies for US casualty treaty
 *	         		2021-11-27 - Add code for 2021-K2 Construction Insurance Services Primary treaty
 *	         		2022-02-16 - Add code for product dept code C2F for PL XOL treaty 
 *	         		2022-03-16 - Round @Occurrence_Limit_USD from 50000000.01 to 50000000.00 so @Occurrence_Limit_USD not > @Occurrence_Part_Of_USD for plcy_nbr P25008G21D
 *	         		2022-04-14 - default limit for policy C068340/001 to $100 if occurrencelimit = 0 - total premium is zero for policy
 *	         		2022-04-28 - Update code for product dept code C2F LOB -9999 for PL XOL treaty 
 *	         		2022-06-01 - Update code for lobcode C4A1,C4B1 for prod dept C2F for PL XOL treaty 
 *	         		2022-06-28 - Update code for lobcode C4Q for prod dept C2F for PL XOL treaty 
 *	         		2022-11-21 - Update code for ventilated policies
 *	         		2022-12-20 - Update code for 22 GENERAL CASUALTY US QS treaty
 *	         		2023-01-18 - Update code for lobcode C44 for prod dept C2F for PL XOL treaty 
 *	         		2023-02-08 - Add code for PCAS UMBRELLA QS treaty
 *	         		2023-03-17 - Update code for lobcode C6F for prod dept C2F for PL XOL treaty 
 *	         		2023-07-19 - Update code for lobcode C4T for prod dept C2F for PL XOL treaty 
 *	         		2023-11-18 - Update code for lobcodes C4R & C6I for prod dept C2F for PL XOL treaty, default limit for policies P35321D22B,P35321D22C,P35321D22D,P35321D22E,P35321D22F to $100 if occurrencelimit = 0 - total premium is zero for policy for acct period 2023/11
 *	         		2023-12-12 - default limit for policies P35321D22B,P35321D22C,P35321D22D,P35321D22E,P35321D22F to $100 if occurrencelimit = 0 - total premium is zero for the policies
 *	         		2024-03-13 - Add lobcode C5MGGL to the PCAS UMB QS allocations
 *	         		2024-04-29 - Add check of vipr data from PL XOL treaty
 *	         		2024-11-21 - default limit for policy P39132G24A to $100 if occurrencelimit = 0 - total premium is zero for the policy
 *	         		2025-07-29 - Update code for lobcode C4N for prod dept C2F for PL XOL treaty 
 *	         		2025-07-30 - Update code for lobcode C47 for prod dept C2F for PL XOL treaty 
 *
 */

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
        @vdtPeriodDate AS DATETIME ,
        @vdtLastDateofMonth AS DATETIME ,
        @v_accounting_period VARCHAR(8) ,
        @v_log_message VARCHAR(4000) ,
        @v_trx_being_processed varchar(255) ,
        @v_layer1_ceiling AS NUMERIC(18,0) ,
        @v_layer2_ceiling AS NUMERIC(18,0) ,
        @v_layer3_ceiling AS NUMERIC(18,0) ,
        @v_layer4_ceiling AS NUMERIC(18,0) ,
        @v_layer1_ceiling_vent AS NUMERIC(18,0) ,
        @v_PLCY_NBR AS VARCHAR(75) ,
        @v_prod_dept_code AS varchar(30) ,
        @v_lob_code AS varchar(255) ,
        @v_assrd_mkt_cap AS varchar(30) ,
        @v_num_mkt_cap AS NUMERIC(18,0) ,
        @v_ASSRD_ANN_REV AS varchar(255) ,
        @v_ASSURED_TOTAL_REVENUE AS varchar(255) ,
        @v_num_assrd_ANN_REV AS NUMERIC(18,0) ,
        @v_num_assrd_TOTAL_REVENUE AS NUMERIC(18,0) ,
        @v_Sector AS varchar(500) ,
        @v_Revenue_US as float ,
        @v_Revenue_ROW as float ,
        @v_Revenue_Total as float ,
        @v_policy_revenue AS NUMERIC(18,0) ,
        @v_IndustryClass AS varchar(250) ,
        @v_DR_PUBLICFLAG AS varchar(255) ,
        @v_SUBMARKETCAP AS varchar(20) ,
        @v_policytype AS varchar(255) ,
        @v_ded1 as varchar(16) ,
        @v_ded2 as varchar(16) ,
        @v_ded3 as varchar(16) ,
        @v_policy_retention decimal(20,2) ,
        @v_prod_cd AS varchar(30) ,
        @v_subid INT ,
        @v_construction as varchar(50) ,
        @v_attach as float ,
        @v_primary_limit as float ,
        @v_recfound as char(1),
        @v_PROP_STOP_LOSS_IND as varchar(3) ,
        @v_PROP_LIMIT AS NUMERIC(18,0) ,
        @v_TOTAL_PROP_TIV AS NUMERIC(18,0) ,
        @v_cc_risk_tiv AS NUMERIC(18,0) ,
        @v_StateGroup AS INT ,
        @v_alloc_pct as float ,
        @v_gc_alloc_coverage as varchar(10) ,
        @v_top_gc_premium as decimal(20,2) ,
        @v_auto_LightMed_pct as float,
        @v_auto_Heavy_pct as float,
        @v_auto_ExtHeavy_pct as float,
        @v_auto_AllOthers_pct as float,
        @v_auto_state_group1_pct as float,
        @v_auto_state_group2_pct as float,
        @v_auto_state_group3_pct as float,
        @v_auto_state_group4_pct as float,
        @v_auto_state_group5_pct as float,
        @v_auto_state_group6_pct as float,
        @v_auto_CW_pct as float,
        @v_auto_sw_type int ,
        @v_auto_state_group int ,
        @v_products_tableA_pct as float,
        @v_products_tableB_pct as float,
        @v_products_tableC_pct as float,
        @v_products_sw_type int ,
        @v_premops_table1_pct as float,
        @v_premops_table2_pct as float,
        @v_premops_table3_pct as float,
        @v_premops_state_groupA_pct as float,
        @v_premops_state_groupB_pct as float,
        @v_premops_state_groupC_pct as float,
        @v_premops_CA_pct as float,
        @v_premops_FL_pct as float,
        @v_premops_IL_pct as float,
        @v_premops_IN_pct as float,
        @v_premops_MA_pct as float,
        @v_premops_MI_pct as float,
        @v_premops_NJ_pct as float,
        @v_premops_NY_pct as float,
        @v_premops_NC_pct as float,
        @v_premops_OH_pct as float,
        @v_premops_PA_pct as float,
        @v_premops_TX_pct as float,
        @v_premops_VA_pct as float,
        @v_premops_WI_pct as float,
        @v_premops_CW_pct as float,
        @v_prem_ops_sw_type int ,
        @v_state_group as varchar(20) ,
        @v_prem_ops_table_number as int ,
        @v_id as varchar(20) ,
        @v_1tom_number1 as float,
        @v_1tom_number2 as float,
        @v_1tom_number3 as float,
        @v_1tom_text1 as varchar(500),
        @v_1tom_text2 as varchar(500),
        @v_1tom_text3 as varchar(500),
        @v_las_limit_type int ,
        @v_las_limit decimal(38,9) ,
        @v_las_lookup decimal(28,10) ,
        @v_pct1 float ,
        @v_pct2 float ,
        @v_las_calc decimal(28,10) ,
        @v_las_value decimal(28,10) ,
        @v_limit_plus_att_las decimal(28,10) ,
        @v_retention_las decimal(28,10) ,
        @v_attach_las decimal(28,10) ,
        @v_las_pct_numerator decimal(28,10) ,
        @v_las_pct_denominator decimal(28,10) ,
        @v_las_pct decimal(21,17) ,
        @v_table_id INT ,
        @v_exposure_name AS varchar(20) ,
        @v_exposure_value numeric(18,0) ,
        @v_ceiling1_plus_att_ret_limit decimal(38,9) ,
        @v_ceiling2_plus_att_ret_limit decimal(38,9) ,
        @v_ceiling3_plus_att_ret_limit decimal(38,9) ,
        @v_limit_plus_att_ret_limit decimal(38,9) ,
        @v_att_ret_limit decimal(38,9) ,
        @v_stacked_limit decimal(38,9) ,
        @v_ceiling1_plus_att_ret_ilf decimal(13,9) ,
        @v_ceiling2_plus_att_ret_ilf decimal(13,9) ,
        @v_ceiling3_plus_att_ret_ilf decimal(13,9) ,
        @v_limit_plus_att_ret_ilf decimal(13,9) ,
        @v_att_ret_ilf decimal(13,9) ,
        @v_stacked_ilf1 decimal(13,9) ,
        @v_stacked_ilf2 decimal(13,9) ,
        @v_stacked_ilf3 decimal(13,9) ,
        @v_ilf_pct_numerator decimal(13,9) ,
        @v_ilf_pct_denominator decimal(13,9) ,
        @v_ilf_pct decimal(21,17) ,
        @v_sir_limit decimal(38,9) ,
        @v_layer1_limit decimal(38,9) ,
        @v_layer2_limit decimal(38,9) ,
        @v_layer3_limit decimal(38,9) ,
        @v_sir_ilf decimal(13,9) ,
        @v_layer1_ilf decimal(13,9) ,
        @v_layer2_ilf decimal(13,9) ,
        @v_layer3_ilf decimal(13,9) ,
        @v_1st_layer_aw_share decimal(13,9) ,
        @v_2nd_layer_aw_share decimal(13,9) ,
        @v_3rd_layer_aw_share decimal(13,9) ,
        @v_1st_layer_pct decimal(13,9) ,
        @v_2nd_layer_pct decimal(13,9) ,
        @v_3rd_layer_pct decimal(13,9) ,
        @v_alloc_check decimal(13,9) ,
        @v_layer1_premium_usd money ,
        @v_layer2_premium_usd money ,
        @v_layer3_premium_usd money ,
        @v_layer4_premium_usd money ,
        @v_layer1_premium_orig money ,
        @v_layer2_premium_orig money ,
        @v_layer3_premium_orig money ,
        @v_layer4_premium_orig money ,
        @v_ACOSubjectPemium money ,
        @v_FacPemiumUSD money ,
        @v_FacPemiumOrig money ,
        @v_wrote_log_data char(1) ,
        @v_first_record char(1) ,
        @v_last_record char(1) ,
        @V_LAST_TREATY_ID INT ,
        @V_LAST_PLCY_NBR varchar(75) ,
        @v_comb_trx_premium_usd money ,
        @v_comb_layer1_premium_usd money ,
        @v_comb_layer2_premium_usd money ,
        @v_comb_layer3_premium_usd money ,
        @v_comb_layer4_premium_usd money ,
        @v_comb_trx_premium_orig money ,
        @v_comb_layer1_premium_orig money ,
        @v_comb_layer2_premium_orig money ,
        @v_comb_layer3_premium_orig money ,
        @v_comb_layer4_premium_orig money ,
        @v_comp_trx_premium_usd money ,
        @v_comp_layer1_premium_usd money ,
        @v_comp_layer2_premium_usd money ,
        @v_comp_layer3_premium_usd money ,
        @v_comp_layer4_premium_usd money ,
        @v_comp_trx_premium_orig money ,
        @v_comp_layer1_premium_orig money ,
        @v_comp_layer2_premium_orig money ,
        @v_comp_layer3_premium_orig money ,
        @v_comp_layer4_premium_orig money,
        @v_med_var_limit decimal(20,2),
        @v_stacked_pol_limit decimal(20,2),
        @v_VentilatedFlag char(1),
        @v_VentilatedPolicy varchar(50),
        @v_VentilatedPolicySectDet varchar(20),
        @v_ventilated_plcy_lkup varchar(50),
        @v_ventlast_Occurrence_Attachment_USD decimal(20,2),
        @v_policy1_limit decimal(20,2),
        @v_ventilated_Occurrence_Limit_USD decimal(20,2),
        @v_ventilated_Occurrence_Part_Of_USD decimal(20,2),
        @v_ventilated_Occurrence_Attachment_USD decimal(20,2),
        @v_ventilated_Agg_Limit_USD decimal(20,2),
        @v_ventilated_Agg_Part_Of_USD decimal(20,2),
        @v_ventilated_Agg_Attachment_USD decimal(20,2),
        @v_ventilated_PLCY_EXPOSURE_USD decimal(20,2),
        @v_ventilated_PLCY_LIMIT_USD decimal(20,2),
        @v_ventilated_PLCY_EXCESS_USD decimal(20,2),
        @v_stacked_Occurrence_Limit_USD decimal(20,2),
        @v_totalgc_Occurrence_Limit_USD decimal(20,2),
        @v_gc_limit_lookup_plcy_nbr AS VARCHAR(75),
        @v_stacked_plcy_nbr AS VARCHAR(75),
        @v_PCAS_UMB_limit decimal(18,0),
        @v_vipr_premium money ,
        @v_vipr_diff_pct float ,
        @v_vipr_multiplier smallint,
        @v_save_AcctPremUSD as money ,
        @v_save_AcctPremOrig as money ,
        @v_save_Occurrence_Limit_USD decimal(20,2) ,
        @v_save_Occurrence_Part_Of_USD decimal(20,2) ,
        @v_save_Occurrence_Attachment_USD decimal(20,2) ,
        @v_save_SIR_USD decimal(20,2) ,
        @v_save_Occurrence_Limit_Orig decimal(20,2) ,
        @v_save_Occurrence_Part_Of_Orig decimal(20,2) ,
        @v_save_Occurrence_Attachment_Orig decimal(20,2) ,
        @v_save_SIR_Orig decimal(20,2) ,
        @v_save_layer1_ceiling AS NUMERIC(18,0) ,
        @v_save_layer2_ceiling AS NUMERIC(18,0) ,
        @v_save_layer3_ceiling AS NUMERIC(18,0) ,
        @v_save_layer4_ceiling AS NUMERIC(18,0) ,
        @v_vipr_alloc_switch varchar(1) = 'N',
        @v_vipr_AcctPremUSD as money ,
        @v_vipr_AcctPremOrig as money ,
        @v_vipr_layer1_premium_usd money ,
        @v_vipr_layer2_premium_usd money ,
        @v_vipr_layer3_premium_usd money ,
        @v_vipr_layer4_premium_usd money ,
        @v_vipr_layer1_premium_orig money ,
        @v_vipr_layer2_premium_orig money ,
        @v_vipr_layer3_premium_orig money ,
        @v_vipr_layer4_premium_orig money ,
        @DeclarationRef AS VARCHAR(50) ,
        @InsuredName AS VARCHAR(1024) ,
        @Risk_Code AS VARCHAR(50) ,
        @Risk_Code_OB AS VARCHAR(50) ,
        @Section AS VARCHAR(50) ,
        @Sum_Insured_Amount AS decimal(30,10) ,
        @Signed_Line_Percent AS decimal(30,10) ,
        @Deductible_Amount AS decimal(30,10) ,
        @AWACPremiumGrossOriginalCurrency AS decimal(30,10) ,
        @v_vipr_ExchangeRate decimal(38,15) ,
        @v_vipr_min_Occurrence_Limit_USD decimal(20,2) ,
        @v_vipr_max_Occurrence_Limit_USD decimal(20,2) 
 
    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        --BEGIN TRANSACTION 
				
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
		set @v_first_record = 'Y'
		set @v_last_record = 'N'
		set @v_wrote_log_data = 'N'
		
		-- Update missing vipr limit amount
		update [EDW_PREPROD].[dbo].[VIPR_Bordereaux_Premium_Combined]
		set [Sum_Insured_Amount] = 16670000.0000000000
		where Declaration_Reference = 'C100601/001' and Insured_Full_Name_or_Company_Name = 'Source Energy As' and [Sum_Insured_Amount] = 0.0000000000

		update [EDW_PREPROD].[dbo].[VIPR_Bordereaux_Premium_Combined]
		set [Sum_Insured_Amount] = 1.0000000000
		where Declaration_Reference in ('C101286/001','C101288/001') and Insured_Full_Name_or_Company_Name = 'Waynes Plumbing Service P/L T/as North Suburban Plumbing' and [Sum_Insured_Amount] = 0.0000000000

		truncate table EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG

		DECLARE @TREATY_ID AS INT ,
		    @TREATY_NAME AS VARCHAR(50) ,
		    @TREATY_TYPE AS VARCHAR(30) ,
		    @POLICY_SOURCE AS VARCHAR(255) ,
		    @TRANSACTION_INSURER_CODE AS VARCHAR(255) ,
		    @TransactionBranchGroup AS VARCHAR(255) ,
		    @TXN_BRCH_CD AS VARCHAR(255) ,
		    @TXN_PROD_DEPT_CD AS VARCHAR(10) ,
		    @TRANSACTION_LINE_OF_BUSIN AS VARCHAR(255) ,
		    @TRANSACTION_ASSURED_CODE AS VARCHAR(255) ,
		    @solvency_II_regulatory_key AS INT ,
		    @PLCY_NBR AS VARCHAR(75) ,
		    @PolicySectionDetailCode AS VARCHAR(30) ,
		    @policyeffdate as datetime ,
		    @policyexpdate as datetime ,
		    @AUDIT_NBR AS VARCHAR(255) ,
		    @STATSHEADERSEQ AS VARCHAR(255) ,
		    @StatsSecSeq AS VARCHAR(255) ,
		    @StatsAmtSeq AS VARCHAR(255) ,
		    @StatsPostingSeq AS VARCHAR(255) ,
		    @StatsLedgerSeq AS VARCHAR(255) ,
		    @EntryDate as datetime ,
		    @AccountingDate as datetime ,
		    @AccountingPeriod AS VARCHAR(8) ,
		    @OriginalCurrencyCode AS VARCHAR(255) ,
		    @ExchangeRate decimal(38,15) ,
		    @AcctPremUSD as money ,
		    @AcctPremOrig as money ,
		    @Occurrence_Limit_USD decimal(20,2) ,
		    @Occurrence_Part_Of_USD decimal(20,2) ,
		    @Occurrence_Attachment_USD decimal(20,2) ,
		    @SIR_USD decimal(20,2) ,
		    @Occurrence_Limit_Orig decimal(20,2) ,
		    @Occurrence_Part_Of_Orig decimal(20,2) ,
		    @Occurrence_Attachment_Orig decimal(20,2) ,
		    @SIR_Orig decimal(20,2) ,
		    @Agg_Limit_USD decimal(20,2) ,
		    @Agg_Part_Of_USD decimal(20,2) ,
		    @Agg_Attachment_USD decimal(20,2) ,
		    @Agg_Limit_Orig decimal(20,2) ,
		    @Agg_Part_Of_Orig decimal(20,2) ,
		    @Agg_Attachment_Orig decimal(20,2) ,
		    @AGG_RETENTION decimal(20,2) ,
		    @PLCY_EXPOSURE_USD decimal(20,2) ,
		    @PLCY_LIMIT_USD decimal(20,2) ,
		    @PLCY_EXCESS_USD decimal(20,2) ,
		    @PLCY_DEDUCTIBLE_USD decimal(20,2) ,
		    @PLCY_EXPOSURE decimal(20,2) ,
		    @PLCY_LIMIT decimal(20,2) ,
		    @PLCY_EXCESS decimal(20,2) ,
		    @PLCY_DEDUCTIBLE decimal(20,2) ,
		    @REINSDESIGNATIONCODE1 AS VARCHAR(10) ,
		    @REINSDESIGNATIONCODE2 AS VARCHAR(10) ,
		    @LAYER1_CEILING AS NUMERIC(18,0) ,
		    @LAYER2_CEILING AS NUMERIC(18,0) ,
		    @LAYER3_CEILING AS NUMERIC(18,0) ,
		    @LAYER4_CEILING AS NUMERIC(18,0) ,
		    @AwwFlag AS VARCHAR(10) ,
		    @MasterAffiliateFlag AS VARCHAR(5) ,
		    @MasterPolicyNumber AS VARCHAR(50) ,
		    @Affiliate_Branch_Group_CD AS VARCHAR(30) ,
		    @AFFILIATE_BRANCH_CD AS VARCHAR(30) ,
		    @AFFILIATE_DEPT_CD AS VARCHAR(30) ,
		    @AFFILIATE_PLCY_LOB_CD AS VARCHAR(30) ,
		    @DARWIN_TRX_ID as int ,
		    @COVERAGE as varchar(10) ,
		    @AGG_LIAB_RETENTION AS VARCHAR(255) ,
		    @AGG_LIAB_EXCH_RT decimal(38,15),
		    @STACKED as varchar(3),
		    @STACKED_OVER_SUBID as int,
		    @STACKED_OVER_PLCY_NBR as varchar(250),
		    @BINDER_MSTR_PLCY_NBR AS VARCHAR(75) 
            
		DECLARE reins_trx_cursor CURSOR
		FOR
			SELECT TREATY_ID
			      ,TREATY_NAME
			      ,TREATY_TYPE
			      ,POLICY_SOURCE
			      ,TRANSACTION_INSURER_CODE
			      ,TransactionBranchGroup
			      ,TXN_BRCH_CD
			      ,TXN_PROD_DEPT_CD
			      ,TRANSACTION_LINE_OF_BUSIN
			      ,TRANSACTION_ASSURED_CODE
			      ,solvency_II_regulatory_key
			      ,PLCY_NBR
			      ,PolicySectionDetailCode
			      ,policyeffdate
			      ,policyexpdate
			      ,AUDIT_NBR
			      ,STATSHEADERSEQ
			      ,StatsSecSeq
			      ,StatsAmtSeq
			      ,StatsPostingSeq
			      ,StatsLedgerSeq
			      ,EntryDate
			      ,AccountingDate
			      ,AccountingPeriod
			      ,OriginalCurrencyCode
			      ,ExchangeRate
			      ,AcctPremUSD
			      ,AcctPremOrig
			      ,[Occurrence Limit (USD)]
			      ,[Occurrence Part Of (USD)]
			      ,[Occurrence Attachment (USD)]
			      ,[SIR (USD)]
			      ,[Occurrence Limit (Orig)]
			      ,[Occurrence Part Of (Orig)]
			      ,[Occurrence Attachment (Orig)]
			      ,[SIR (Orig)]
			      ,[Agg Limit (USD)]
			      ,[Agg Part Of (USD)]
			      ,[Agg Attachment (USD)]
			      ,[Agg Limit (Orig)]
			      ,[Agg Part Of (Orig)]
			      ,[Agg Attachment (Orig)]
			      ,AGG_RETENTION
			      ,PLCY_EXPOSURE_USD
			      ,PLCY_LIMIT_USD
			      ,PLCY_EXCESS_USD
			      ,PLCY_DEDUCTIBLE_USD
			      ,PLCY_EXPOSURE
			      ,PLCY_LIMIT
			      ,PLCY_EXCESS
			      ,PLCY_DEDUCTIBLE
			      ,REINSDESIGNATIONCODE1
			      ,REINSDESIGNATIONCODE2
			      ,LAYER1_CEILING
			      ,LAYER2_CEILING
			      ,LAYER3_CEILING
			      ,LAYER4_CEILING
			      ,AwwFlag
			      ,MasterAffiliateFlag
			      ,MasterPolicyNumber
			      ,Affiliate_Branch_Group_CD
			      ,AFFILIATE_BRANCH_CD
			      ,AFFILIATE_DEPT_CD
			      ,AFFILIATE_PLCY_LOB_CD
			      ,DARWIN_TRX_ID
			      ,COVERAGE
			      ,AGG_LIAB_RETENTION
			      ,AGG_LIAB_EXCH_RT
			      ,stacked
			      ,stacked_over_subid
			      ,stacked_over_plcy_nbr
			      ,BINDER_MSTR_PLCY_NBR
			  FROM EDW_PREPROD.dbo.v_treaty_allocated_trxs
			  where TREATY_TYPE not in ('NA Property XOL','Programs Prop XOL')
			  order by TREATY_ID,PLCY_NBR,EntryDate
			  option (force order)
			  
		OPEN reins_trx_cursor

    ALLOCATELOOP:

		FETCH NEXT FROM reins_trx_cursor INTO @TREATY_ID, @TREATY_NAME, @TREATY_TYPE, @POLICY_SOURCE, @TRANSACTION_INSURER_CODE,
                                              @TransactionBranchGroup, @TXN_BRCH_CD, @TXN_PROD_DEPT_CD, @TRANSACTION_LINE_OF_BUSIN,
                                              @TRANSACTION_ASSURED_CODE, @solvency_II_regulatory_key, @PLCY_NBR, @PolicySectionDetailCode,
                                              @policyeffdate, @policyexpdate, @AUDIT_NBR, @STATSHEADERSEQ, @StatsSecSeq, @StatsAmtSeq,
                                              @StatsPostingSeq, @StatsLedgerSeq, @EntryDate, @AccountingDate, @AccountingPeriod, @OriginalCurrencyCode,
                                              @ExchangeRate, @AcctPremUSD, @AcctPremOrig, @Occurrence_Limit_USD, @Occurrence_Part_Of_USD,
                                              @Occurrence_Attachment_USD, @SIR_USD, @Occurrence_Limit_Orig, @Occurrence_Part_Of_Orig,
                                              @Occurrence_Attachment_Orig, @SIR_Orig, @Agg_Limit_USD, @Agg_Part_Of_USD, @Agg_Attachment_USD,
                                              @Agg_Limit_Orig, @Agg_Part_Of_Orig, @Agg_Attachment_Orig, @AGG_RETENTION, @PLCY_EXPOSURE_USD, @PLCY_LIMIT_USD,
                                              @PLCY_EXCESS_USD, @PLCY_DEDUCTIBLE_USD, @PLCY_EXPOSURE, @PLCY_LIMIT, @PLCY_EXCESS, @PLCY_DEDUCTIBLE,
                                              @REINSDESIGNATIONCODE1, @REINSDESIGNATIONCODE2,
                                              @LAYER1_CEILING, @LAYER2_CEILING, @LAYER3_CEILING, @LAYER4_CEILING, @AwwFlag, @MasterAffiliateFlag,
                                              @MasterPolicyNumber, @Affiliate_Branch_Group_CD, @AFFILIATE_BRANCH_CD, @AFFILIATE_DEPT_CD,
                                              @AFFILIATE_PLCY_LOB_CD, @DARWIN_TRX_ID, @COVERAGE, @AGG_LIAB_RETENTION, @AGG_LIAB_EXCH_RT,
                                              @STACKED, @STACKED_OVER_SUBID, @STACKED_OVER_PLCY_NBR, @BINDER_MSTR_PLCY_NBR
                                         
		IF @@FETCH_STATUS <> 0 
			BEGIN
				set @v_last_record = 'Y'
				GOTO ALLOCATECOMPARE
			END
        
		-- Ignore these policies as they were corrected using Aorta data
		if @PLCY_NBR in ('P14675Z16A','P14674K16A','P14948E16A','P15247E16A','P15246V16A','P15694B16A','P16097G16A','P16329B16A',
		                 'P16688G16A','P17072N16A','P17349L16A','P17591B16A','P17813J16A','P20196C16A','P17815F17A','P18146A17A',
		                 'P18544S17A','P18850G17A','P19116B17A','P19414D17A','P19685Z17A','P20195Q17A','P20463Z17A','P20758N17A',
		                 'P21028D17A','P21378L17A','P21629J17A','P21866Q17A','P21626E18A','P21862B18A')
			BEGIN
				GOTO ALLOCATELOOP
			END

		-- Ignore these transactions as they sum to $0 and the polcies don't have a limit and would fail allocation
		if @AUDIT_NBR in ('3608647','3608631','3608645','3608629','LL1356008','LL1469885','LL1355588','LL1469884')
			BEGIN
				GOTO ALLOCATELOOP
			END

		IF @v_first_record = 'Y'
			BEGIN
				set @v_first_record = 'N'
				GOTO ALLOCATENEWITEM
			END
				
		IF @TREATY_ID = @V_LAST_TREATY_ID and @PLCY_NBR = @V_LAST_PLCY_NBR
			BEGIN
				GOTO ALLOCATESTART
			END
		   
    ALLOCATECOMPARE:

		SELECT @v_comp_trx_premium_usd=ISNULL(sum(transaction_prm_usd),0),
		       @v_comp_layer1_premium_usd=ISNULL(sum(layer1_prm_usd),0),
		       @v_comp_layer2_premium_usd=ISNULL(sum(layer2_prm_usd),0),
		       @v_comp_layer3_premium_usd=ISNULL(sum(layer3_prm_usd),0),
		       @v_comp_layer4_premium_usd=ISNULL(sum(layer4_prm_usd),0), 
		       @v_comp_trx_premium_orig=ISNULL(sum(transaction_prm_orig),0),
		       @v_comp_layer1_premium_orig=ISNULL(sum(layer1_prm_orig),0),
		       @v_comp_layer2_premium_orig=ISNULL(sum(layer2_prm_orig),0),
		       @v_comp_layer3_premium_orig=ISNULL(sum(layer3_prm_orig),0),
		       @v_comp_layer4_premium_orig=ISNULL(sum(layer4_prm_orig),0)
		FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM alloctrx INNER JOIN
			EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS 
			  ON alloctrx.AUDIT_NBR = TDS.AUDIT_NBR and
				 alloctrx.STATSHEADERSEQ = TDS.STATSHEADERSEQ and
				 alloctrx.StatsSecSeq = TDS.StatsSecSeq and
				 alloctrx.StatsAmtSeq = TDS.StatsAmtSeq and
				 alloctrx.StatsPostingSeq = TDS.StatsPostingSeq INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID
		WHERE alloctrx.AccountingPeriod <= @v_accounting_period
		AND alloctrx.treaty_id = @V_LAST_TREATY_ID
		AND MAP_POLICY.PLCY_NBR = @V_LAST_PLCY_NBR
		
		IF NOT (@v_comp_trx_premium_usd = @v_comb_trx_premium_usd and
		        @v_comp_layer1_premium_usd = @v_comb_layer1_premium_usd and
		        @v_comp_layer2_premium_usd = @v_comb_layer2_premium_usd and
		        @v_comp_layer3_premium_usd = @v_comb_layer3_premium_usd and
		        @v_comp_layer4_premium_usd = @v_comb_layer4_premium_usd and
		        @v_comp_trx_premium_orig = @v_comb_trx_premium_orig and
		        @v_comp_layer1_premium_orig = @v_comb_layer1_premium_orig and
		        @v_comp_layer2_premium_orig = @v_comb_layer2_premium_orig and
		        @v_comp_layer3_premium_orig = @v_comb_layer3_premium_orig and
		        @v_comp_layer4_premium_orig = @v_comb_layer4_premium_orig)
		BEGIN
			set @v_wrote_log_data = 'Y'
			SET @v_log_message = 'Allocation does not balance: Treaty ID: ' + convert(varchar(10),@V_LAST_TREATY_ID) +
				' Plcy Nbr: ' + @V_LAST_PLCY_NBR + 
				' Calc trx prem usd: ' + convert(varchar(40),@v_comb_trx_premium_usd) +
				' Calc layer1 prem usd: ' + convert(varchar(40),@v_comb_layer1_premium_usd) +
				' Calc layer2 prem usd: ' + convert(varchar(40),@v_comb_layer2_premium_usd) +
				' Calc layer3 prem usd: ' + convert(varchar(40),@v_comb_layer3_premium_usd) +
				' Calc layer4 prem usd: ' + convert(varchar(40),@v_comb_layer4_premium_usd) +
				' Calc trx prem orig: ' + convert(varchar(40),@v_comb_trx_premium_orig) +
				' Calc layer1 prem orig: ' + convert(varchar(40),@v_comb_layer1_premium_orig) +
				' Calc layer2 prem orig: ' + convert(varchar(40),@v_comb_layer2_premium_orig) +
				' Calc layer3 prem orig: ' + convert(varchar(40),@v_comb_layer3_premium_orig) +
				' Calc layer4 prem orig: ' + convert(varchar(40),@v_comb_layer4_premium_orig)
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG
				(time_stamp,procedure_name,error_message)
				VALUES (getdate(),@v_process_name,@v_log_message) 
			SET @v_log_message = 'Allocation does not balance: Treaty ID: ' + convert(varchar(10),@V_LAST_TREATY_ID) +
				' Plcy Nbr: ' + @V_LAST_PLCY_NBR + 
				' Load trx prem usd: ' + convert(varchar(40),@v_comp_trx_premium_usd) +
				' Load layer1 prem usd: ' + convert(varchar(40),@v_comp_layer1_premium_usd) +
				' Load layer2 prem usd: ' + convert(varchar(40),@v_comp_layer2_premium_usd) +
				' Load layer3 prem usd: ' + convert(varchar(40),@v_comp_layer3_premium_usd) +
				' Load layer4 prem usd: ' + convert(varchar(40),@v_comp_layer4_premium_usd) +
				' Load trx prem orig: ' + convert(varchar(40),@v_comp_trx_premium_orig) +
				' Load layer1 prem orig: ' + convert(varchar(40),@v_comp_layer1_premium_orig) +
				' Load layer2 prem orig: ' + convert(varchar(40),@v_comp_layer2_premium_orig) +
				' Load layer3 prem orig: ' + convert(varchar(40),@v_comp_layer3_premium_orig) +
				' Load layer4 prem orig: ' + convert(varchar(40),@v_comp_layer4_premium_orig)
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG
				(time_stamp,procedure_name,error_message)
				VALUES (getdate(),@v_process_name,@v_log_message) 
		END
		   
		IF @v_last_record = 'Y'
			BEGIN
				GOTO ALLOCATEFINISH
			END

    ALLOCATENEWITEM:

		SET @V_LAST_TREATY_ID = @TREATY_ID
		SET @V_LAST_PLCY_NBR = @PLCY_NBR
		
		SET @v_comb_trx_premium_usd = 0
		SET @v_comb_layer1_premium_usd = 0
		SET @v_comb_layer2_premium_usd = 0
		SET @v_comb_layer3_premium_usd = 0
		SET @v_comb_layer4_premium_usd = 0
		SET @v_comb_trx_premium_orig = 0
		SET @v_comb_layer1_premium_orig = 0
		SET @v_comb_layer2_premium_orig = 0
		SET @v_comb_layer3_premium_orig = 0
		SET @v_comb_layer4_premium_orig = 0

    ALLOCATESTART:

		SET @v_trx_being_processed = @AUDIT_NBR + '-' + ISNULL(@STATSHEADERSEQ,'0') + '-' + ISNULL(@StatsSecSeq,'0') + '-' + ISNULL(@StatsAmtSeq,'0') + '-' +ISNULL( @StatsPostingSeq,'0') + '-' + ISNULL(@StatsLedgerSeq,'0')

		SET @v_layer1_ceiling = ISNULL(@LAYER1_CEILING,0)
		SET @v_layer2_ceiling = ISNULL(@LAYER2_CEILING,0)
		SET @v_layer3_ceiling = ISNULL(@LAYER3_CEILING,0)
		SET @v_layer4_ceiling = ISNULL(@LAYER4_CEILING,0)
        
		SET @v_layer1_premium_usd = 0
		SET @v_layer2_premium_usd = 0
		SET @v_layer3_premium_usd = 0
		SET @v_layer4_premium_usd = 0
		SET @v_layer1_premium_orig = 0
		SET @v_layer2_premium_orig = 0
		SET @v_layer3_premium_orig = 0
		SET @v_layer4_premium_orig = 0

		IF ISNULL(@AwwFlag,'*') = 'Y' and ISNULL(@MasterAffiliateFlag,'*') in ('A','S')
			BEGIN
				SET @v_PLCY_NBR = @MasterPolicyNumber
				SET @v_prod_dept_code = @AFFILIATE_DEPT_CD
				SET @v_lob_code = @AFFILIATE_PLCY_LOB_CD
			END
		ELSE
			BEGIN
				SET @v_PLCY_NBR = @PLCY_NBR
				SET @v_prod_dept_code = @TXN_PROD_DEPT_CD
				SET @v_lob_code = @TRANSACTION_LINE_OF_BUSIN
			END

		IF @v_vipr_alloc_switch <> 'N'
			BEGIN
				SET @v_vipr_alloc_switch = 'N'
				CLOSE reins_vipr_cursor
				DEALLOCATE reins_vipr_cursor
			END

		SET @v_VentilatedFlag = 'N'
		SET @v_layer1_ceiling_vent = ISNULL(@LAYER1_CEILING,0)

		if @TREATY_TYPE = 'GCASIA'
		BEGIN
			GOTO ALLOCATE_GCASIA
		END
			
		if @TREATY_TYPE = 'GBLCS'
		BEGIN
			GOTO ALLOCATE_GBLCS
		END
			
		if @TREATY_TYPE = 'General Casualty'
		BEGIN
			GOTO ALLOCATE_GENCAS
		END
			
		if @TREATY_TYPE = 'General Casualty2'
		BEGIN
			GOTO ALLOCATE_GENCAS2
		END
			
		if @TREATY_TYPE = 'Programs Prop XOL'
		BEGIN
			GOTO ALLOCATE_PROGPROPXOL
		END
			
		if @TREATY_TYPE = 'PCAS UMB QS'
		BEGIN
			GOTO ALLOCATE_PCASUMBQS
		END
		
		-- Check reinsuance desigination code to see if transaction applies to treaty for OPENBOX source
		if @POLICY_SOURCE = 'OPENBOX' and ISNULL(@REINSDESIGNATIONCODE2,'RD101') = 'OBNT'
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Agg_Limit_USD,0) <> 0
		BEGIN
			SET @Occurrence_Limit_USD = @Agg_Limit_USD
			SET @Occurrence_Part_Of_USD = @Agg_Part_Of_USD
			SET @Occurrence_Attachment_USD = @Agg_Attachment_USD
			SET @Occurrence_Limit_Orig = @Agg_Limit_Orig
			SET @Occurrence_Part_Of_Orig = @Agg_Part_Of_Orig
			SET @Occurrence_Attachment_Orig = @Agg_Attachment_Orig
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			SET @Occurrence_Limit_USD = @PLCY_EXPOSURE_USD
			SET @Occurrence_Part_Of_USD = @PLCY_LIMIT_USD
			SET @Occurrence_Attachment_USD = @PLCY_EXCESS_USD
			SET @Occurrence_Limit_Orig = @PLCY_EXPOSURE
			SET @Occurrence_Part_Of_Orig = @PLCY_LIMIT
			SET @Occurrence_Attachment_Orig = @PLCY_EXCESS
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and @PLCY_NBR in ('C059520/007','C068340/001','APBDSB0010361900','APBDSB0010362001_1','P28896D20A','P39132G24A')
		BEGIN
			SET @Occurrence_Limit_USD = 100
			SET @Occurrence_Part_Of_USD = 100
			SET @Occurrence_Attachment_USD = 0
			SET @Occurrence_Limit_Orig = 1000
			SET @Occurrence_Part_Of_Orig = 1000
			SET @Occurrence_Attachment_Orig = 0
		END
		
		IF @PLCY_NBR in ('P29708N25D','P29708N25E','P29708N25F')
		BEGIN
			SET @Occurrence_Limit_USD = round(@Occurrence_Limit_USD,0)
			SET @Occurrence_Limit_Orig = round(@Occurrence_Limit_Orig,0)
		END
		
		IF ISNULL(@Occurrence_Limit_USD,0) = 0
		BEGIN
			SET @v_log_message = 'Invalid Occurrence_Limit_USD: ' + convert(varchar(40),@Occurrence_Limit_USD)
			GOTO ALLOCATEWRITELOG
		END
		
		IF ISNULL(@Occurrence_Part_Of_USD,0) = 0
		BEGIN
			SET @Occurrence_Part_Of_USD = @Occurrence_Limit_USD
		END

		IF @Occurrence_Limit_USD > @Occurrence_Part_Of_USD and @PLCY_NBR = 'P24354D20A' and @Occurrence_Limit_USD = 25000000.05
		BEGIN
			SET @Occurrence_Limit_USD = 25000000.00
		END

		IF @Occurrence_Limit_USD > @Occurrence_Part_Of_USD and @PLCY_NBR = 'P25008G21D' and @Occurrence_Limit_USD = 50000000.01
		BEGIN
			SET @Occurrence_Limit_USD = 50000000.00
		END

		IF @Occurrence_Limit_USD > @Occurrence_Part_Of_USD
		BEGIN
			SET @v_log_message = 'Occurrence_Limit_USD > Occurrence_Part_Of_USD: ' + convert(varchar(40),@Occurrence_Limit_USD) + ' - ' + convert(varchar(40),@Occurrence_Part_Of_USD)
			GOTO ALLOCATEWRITELOG
		END

		if @treaty_type= 'Medical VariableQS'
		begin
		   goto ALLOCATE_MEDICAL_VARQS
		end		
		
		if @TREATY_TYPE = 'K2CISPrimary'
		BEGIN
			GOTO ALLOCATE_K2CISPrimary
		END
		
		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD
		BEGIN
			SET @v_layer1_ceiling = round(@v_layer1_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD and isnull(@v_layer2_ceiling,999999999999999) <> 999999999999999
		BEGIN
			SET @v_layer2_ceiling = round(@v_layer2_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD and isnull(@v_layer3_ceiling,999999999999999) <> 999999999999999
		BEGIN
			SET @v_layer3_ceiling = round(@v_layer3_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD and isnull(@v_layer4_ceiling,999999999999999) <> 999999999999999
		BEGIN
			SET @v_layer4_ceiling = round(@v_layer4_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
		if @TREATY_TYPE = 'Professional Lines'
		BEGIN
			GOTO ALLOCATE_PL
		END
			
		if @TREATY_TYPE = 'Global PLQS'
		BEGIN
			GOTO ALLOCATE_GlobalPLQS
		END
			
		if @TREATY_TYPE in ('Healthcare','PL XOL','PL Quota Share')
		BEGIN
			GOTO ALLOCATE_PL_HEALTHCARE
		END
			
		SET @v_log_message = 'Invalid treaty type found: ' + @TREATY_TYPE
		
		GOTO ALLOCATEWRITELOG

    ALLOCATE_GCASIA:

		SET @v_1st_layer_pct = 1
		
		-- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATE_GCASIA_CALC
		END
        
		IF ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD107','RD108') and ISNULL(@REINSDESIGNATIONCODE2,'ASIAP') <> 'ASIAP'
		BEGIN
			GOTO ALLOCATE_GCASIA_CALC
		END
        
		-- For General Casualty policies - only allocate policies attaching at < $10M USD
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%' and @Occurrence_Attachment_USD >= 10000000
		BEGIN
			GOTO ALLOCATE_GCASIA_CALC
		END
		
		-- For Environmental policies - $5M xs $5M attach to the treaty, use glbcs allocation code
		if @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%'
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATE_GBLCS_CHECK_LIMITS
		END
		
		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @COVERAGE)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		SET @v_sir_limit = @SIR_USD + @Occurrence_Attachment_USD
		SET @v_layer1_limit = @v_layer1_ceiling + @SIR_USD + @Occurrence_Attachment_USD

		IF @Occurrence_Part_Of_USD + @SIR_USD + @Occurrence_Attachment_USD > @v_layer2_ceiling
			BEGIN
				SET @v_layer2_limit = @v_layer2_ceiling
			END
		ELSE
			BEGIN
				SET @v_layer2_limit = @Occurrence_Part_Of_USD + @SIR_USD + @Occurrence_Attachment_USD
			END
			
		SET @v_layer3_limit = @Occurrence_Part_Of_USD + @SIR_USD + @Occurrence_Attachment_USD

		SET @v_sir_ilf = NULL
		SET @v_layer1_ilf = NULL
		SET @v_layer2_ilf = NULL
		SET @v_layer3_ilf = NULL
		
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%'
		BEGIN
			SET @v_sir_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_sir_limit)
			SET @v_layer1_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_layer1_limit)
			SET @v_layer2_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_layer2_limit)
			SET @v_layer3_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_layer3_limit)
		END

		if @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%'
		BEGIN
			SET @v_sir_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_sir_limit)
			SET @v_layer1_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_layer1_limit)
			SET @v_layer2_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_layer2_limit)
			SET @v_layer3_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_layer3_limit)
		END

		if @v_prod_dept_code = 'C3'
		BEGIN
			SET @v_sir_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_sir_limit)
			SET @v_layer1_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_layer1_limit)
			SET @v_layer2_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_layer2_limit)
			SET @v_layer3_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_layer3_limit)
		END

		if @v_sir_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-1 limit: ' + convert(varchar(40),@v_sir_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_layer1_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-2 limit: ' + convert(varchar(40),@v_layer1_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_layer2_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-3 limit: ' + convert(varchar(40),@v_layer2_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_layer3_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-4 limit: ' + convert(varchar(40),@v_layer3_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_layer2_ilf < @v_layer1_ilf
		BEGIN
			GOTO ALLOCATE_GCASIA_CALC
		END
		
		SET @v_1st_layer_aw_share = (@v_layer1_ilf - @v_sir_ilf) * (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD)
		SET @v_2nd_layer_aw_share = (@v_layer2_ilf - @v_layer1_ilf) * (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD)
		SET @v_3rd_layer_aw_share = (@v_layer3_ilf - @v_layer2_ilf) * (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD)
		
		SET @v_1st_layer_pct = @v_1st_layer_aw_share / (@v_1st_layer_aw_share + @v_2nd_layer_aw_share + @v_3rd_layer_aw_share)
		SET @v_2nd_layer_pct = @v_2nd_layer_aw_share / (@v_1st_layer_aw_share + @v_2nd_layer_aw_share + @v_3rd_layer_aw_share)
		SET @v_3rd_layer_pct = 1 - @v_1st_layer_pct - @v_2nd_layer_pct

		SET @v_alloc_check = (@v_layer2_ilf - @v_layer1_ilf) / (@v_layer3_ilf - @v_sir_ilf)
		
		if round(@v_2nd_layer_pct,5) <> round(@v_alloc_check,5)
		BEGIN
			SET @v_log_message = 'GCASIA ilf balance issue: ' + convert(varchar(40), @v_2nd_layer_pct) + ' - '  + convert(varchar(40), @v_alloc_check)
			GOTO ALLOCATEWRITELOG
		END

    ALLOCATE_GCASIA_CALC:

		if @v_1st_layer_pct >= 1
			BEGIN
				SET @v_layer1_premium_usd = @AcctPremUSD
				SET @v_layer1_premium_orig = @AcctPremOrig
			END
		ELSE		
			BEGIN
				SET @v_layer1_premium_usd = ROUND(@AcctPremUSD*@v_1st_layer_pct,2)
				SET @v_layer2_premium_usd = ROUND(@AcctPremUSD*@v_2nd_layer_pct,2)
				SET @v_layer3_premium_usd = @AcctPremUSD - @v_layer1_premium_usd - @v_layer2_premium_usd
				SET @v_layer1_premium_orig = ROUND(@AcctPremOrig*@v_1st_layer_pct,2)
				SET @v_layer2_premium_orig = ROUND(@AcctPremOrig*@v_2nd_layer_pct,2)
				SET @v_layer3_premium_orig = @AcctPremOrig - @v_layer1_premium_orig - @v_layer2_premium_orig
			END
        
		GOTO ALLOCATEINSERT

    ALLOCATE_GBLCS:

		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		-- For Environmental policies, 2014 gbl cas treaty - coverage is only thru 6/30/2014 - moved to US environmental QS treaty starting 7/1/2014
		if @TREATY_ID = 139 and @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%' and @policyeffdate >= '7/1/2014'
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For Environmental policies, 2015 gbl cas treaty - coverage starts 7/1/2015 - US environmental QS treaty covers thru 6/30/2015
		if @TREATY_ID = 150 and @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%' and @policyeffdate < '7/1/2015'
		BEGIN
			GOTO ALLOCATEINSERT
		END

		if @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			SET @REINSDESIGNATIONCODE1 = 'RD107'
			SET @SIR_USD = ISNULL(@PLCY_DEDUCTIBLE_USD,0)
			SET @SIR_Orig = ISNULL(@PLCY_DEDUCTIBLE,0)
		END

		if @v_prod_dept_code = 'C3' and @TransactionBranchGroup = 'Europe' and @REINSDESIGNATIONCODE1 in ('RD101','RD102','RD109','RD110') and @REINSDESIGNATIONCODE2 = ''
		BEGIN
			set @REINSDESIGNATIONCODE2 = 'HUKPR'
		END

		-- Check reinsuance desigination code to see if transaction applies to treaty

		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEINSERT
		END
        
		IF ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD107','RD108') and ISNULL(@REINSDESIGNATIONCODE2,'GBLCS') not in ('GBLCS','HUKPR','HUKPU','HEUPR','HEUPU','HCPAP')
		BEGIN
			GOTO ALLOCATEINSERT
		END
        
		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			SET @Occurrence_Limit_USD = @PLCY_EXPOSURE_USD
			SET @Occurrence_Part_Of_USD = @PLCY_LIMIT_USD
			SET @Occurrence_Attachment_USD = @PLCY_EXCESS_USD
			SET @Occurrence_Limit_Orig = @PLCY_EXPOSURE
			SET @Occurrence_Part_Of_Orig = @PLCY_LIMIT
			SET @Occurrence_Attachment_Orig = @PLCY_EXCESS
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'WEBSURE' and @AUDIT_NBR in ('11.91388',
			'11.92945',
			'11.98718',
			'11.99378',
			'11.98791',
			'11.99241',
			'11.98702',
			'11.98812',
			'11.114761',
			'11.112789',
			'11.115918',
			'11.120056',
			'11.120488',
			'11.121816',
			'11.122019',
			'11.121807',
			'11.122892',
			'-11.91388',
			'-11.92945',
			'-11.98718',
			'-11.99378',
			'-11.98791',
			'-11.99241',
			'-11.98702',
			'-11.98812',
			'11.1348185',
			'11.1348253',
			'11.1348148',
			'11.1348156',
			'11.1374375')
		BEGIN
			GOTO ALLOCATEINSERT
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'WEBSURE' and 
		          @PLCY_NBR = 'AWCD00549/215923' and @AccountingPeriod in ('2018/05','2018/06')
		BEGIN
			GOTO ALLOCATEINSERT
		END

    ALLOCATE_GBLCS_CHECK_LIMITS:

		IF ISNULL(@Occurrence_Limit_USD,0) = 0
		BEGIN
			SET @v_log_message = 'Invalid Occurrence_Limit_USD: ' + convert(varchar(40),ISNULL(@Occurrence_Limit_USD,0))
			GOTO ALLOCATEWRITELOG
		END
		
		IF ISNULL(@Occurrence_Part_Of_USD,0) = 0
		BEGIN
			SET @Occurrence_Part_Of_USD = @Occurrence_Limit_USD
		END

		IF @Occurrence_Limit_USD > @Occurrence_Part_Of_USD
		BEGIN
			SET @v_log_message = 'Occurrence_Limit_USD > Occurrence_Part_Of_USD: ' + convert(varchar(40),@Occurrence_Limit_USD) + ' - ' + convert(varchar(40),@Occurrence_Part_Of_USD)
			GOTO ALLOCATEWRITELOG
		END
		
		if @POLICY_SOURCE = 'WEBSURE' and @Occurrence_Attachment_USD is null
		BEGIN
			SET @Occurrence_Attachment_USD = 0
		END

		if @POLICY_SOURCE = 'WEBSURE' and @Occurrence_Attachment_orig is null
		BEGIN
			SET @Occurrence_Attachment_orig = 0
		END

		if @POLICY_SOURCE = 'WEBSURE' and @SIR_USD is null
		BEGIN
			SET @SIR_USD = 0
		END

		if @POLICY_SOURCE = 'WEBSURE' and @SIR_Orig is null
		BEGIN
			SET @SIR_Orig = 0
		END

		-- For General Casualty policies - only allocate policies attaching at < $5M GBP if issuing currency is GBP
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%' and @OriginalCurrencyCode = 'GBP' and @Occurrence_Attachment_orig >= 5000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For General Casualty policies - only allocate policies attaching at < $10M EUR if issuing currency is EUR
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%' and @OriginalCurrencyCode = 'EUR' and @Occurrence_Attachment_orig >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For General Casualty policies - only allocate policies attaching at < $10M USD if issuing currency is not GBP or EUR
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%' and @OriginalCurrencyCode not in ('GBP','EUR') and @Occurrence_Attachment_USD >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END
		
		-- For Websure General Casualty policies - only allocate policies attaching at < $5M GBP if issuing currency is GBP
		if @v_prod_dept_code = 'CD' and @OriginalCurrencyCode = 'GBP' and @Occurrence_Attachment_orig >= 5000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For Websure General Casualty policies - only allocate policies attaching at < $10M EUR if issuing currency is EUR
		if @v_prod_dept_code = 'CD' and @OriginalCurrencyCode = 'EUR' and @Occurrence_Attachment_orig >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For Websure General Casualty policies - only allocate policies attaching at < $10M USD if issuing currency is not GBP or EUR
		if @v_prod_dept_code = 'CD' and @OriginalCurrencyCode not in ('GBP','EUR') and @Occurrence_Attachment_USD >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END
		
		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD
		BEGIN
			SET @v_layer1_ceiling = round(@v_layer1_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer2_ceiling = round(@v_layer2_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer3_ceiling = round(@v_layer3_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer4_ceiling = round(@v_layer4_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
		-- For Environmental policies - $5M xs $5M attach to the treaty for the 2013 & 2014 treaties, 2015 treaty is same for all C1
		if @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%' and @TREATY_ID < 150
		BEGIN
			SET @v_layer1_ceiling = 5000000 / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD)
			SET @v_layer2_ceiling = 10000000 / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD)
		END
		
		IF @Occurrence_Part_Of_USD <= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEINSERT
		END

		set @v_gc_alloc_coverage = @COVERAGE

		if @v_prod_dept_code = 'C3' and @TransactionBranchGroup = 'Asia'
		BEGIN
			set @v_gc_alloc_coverage = 'ASIA'
		END

		if @v_prod_dept_code = 'C3' and @TransactionBranchGroup = 'Europe'
		BEGIN
			set @v_gc_alloc_coverage = @REINSDESIGNATIONCODE2
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @v_gc_alloc_coverage)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ceiling1_plus_att_ret_limit = @v_layer1_ceiling + @Occurrence_Attachment_USD + @SIR_USD

		if @v_layer2_ceiling = 0 or @v_layer2_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = @v_layer2_ceiling + @Occurrence_Attachment_USD + @SIR_USD
			END
		
		if @v_layer3_ceiling = 0 or @v_layer3_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = @v_layer3_ceiling + @Occurrence_Attachment_USD + @SIR_USD
			END
		
		SET @v_limit_plus_att_ret_limit = @Occurrence_Part_Of_USD + @Occurrence_Attachment_USD + @SIR_USD
		SET @v_att_ret_limit = @Occurrence_Attachment_USD + @SIR_USD

		SET @v_ceiling1_plus_att_ret_ilf = NULL
		SET @v_ceiling2_plus_att_ret_ilf = NULL
		SET @v_ceiling3_plus_att_ret_ilf = NULL
		SET @v_limit_plus_att_ret_ilf = NULL
		SET @v_att_ret_ilf = NULL
		
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%'
		BEGIN
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_att_ret_limit)
		END

		if @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%'
		BEGIN
			SET @v_exposure_value = NULL
			SELECT @v_exposure_value = ISNULL(Revenue_US,0) + ISNULL(Revenue_ROW,0)
				FROM EDW_PREPROD.dbo.LOOKUP_POLICY_SPECIFIC_REVENUE
				where PolicyNumber = @v_PLCY_NBR
			IF @v_exposure_value is null
				BEGIN
					IF @PLCY_NBR in ('C020423/001','P07095F18B')
						BEGIN
							SET @v_exposure_value = 50000001
						END
					ELSE
						BEGIN
							SET @v_log_message = 'Unable to find total revenues for policy: ' + @v_PLCY_NBR
							GOTO ALLOCATEWRITELOG
						END
				END
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_att_ret_limit)
		END

		if @v_prod_dept_code = 'C3'
		BEGIN
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_att_ret_limit)
		END

		if @v_prod_dept_code = 'CD'
		BEGIN
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_att_ret_limit)
		END

		if @v_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-5 limit: ' + convert(varchar(40),@v_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_limit_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-6 limit: ' + convert(varchar(40),@v_limit_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling1_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-7 limit: ' + convert(varchar(40),@v_ceiling1_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling2_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-8 limit: ' + convert(varchar(40),@v_ceiling2_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling3_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-9 limit: ' + convert(varchar(40),@v_ceiling3_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		GOTO ALLOCATEUSINGILFS

    ALLOCATE_GENCAS:

		-- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

		SET @v_subid = NULL
		
		SELECT @v_subid = DR_SUBMISSIONID,
		       @v_construction = CONSTRUCTION
			FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
			where PLCY_NBR = @v_PLCY_NBR

		IF @v_subid is null
			BEGIN
				If ISNULL(@MasterAffiliateFlag,'*') = 'S'
				BEGIN
					SET @v_construction = 'No'
				END
			ELSE	
				BEGIN
					SET @v_log_message = 'Unable to find darwin policy info for: ' + @v_PLCY_NBR
					GOTO ALLOCATEWRITELOG
				END
			END
			
/* Check for construction account, if so update layer1 ceiling to $10M for treaty years 2009, 2010, 2011 & 2012 */

		if @TREATY_ID < 99 and @v_construction = 'Yes'
			BEGIN
				SET @v_layer1_ceiling = 10000000
			END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0
		BEGIN
			SET @v_log_message = 'Invalid Occurrence_Limit_USD: ' + convert(varchar(40),@Occurrence_Limit_USD)
			GOTO ALLOCATEWRITELOG
		END
		
		IF ISNULL(@Occurrence_Part_Of_USD,0) > @Occurrence_Limit_USD
		BEGIN
			SET @Occurrence_Limit_USD = @Occurrence_Part_Of_USD
		END

		if @POLICY_SOURCE = 'DRAGON'
			BEGIN
				SET @v_gc_alloc_coverage = @COVERAGE
			END
		ELSE
			BEGIN
				SET @v_gc_alloc_coverage = null
				SELECT TOP 1 @v_gc_alloc_coverage = TDS.COVERAGE, @v_top_gc_premium = SUM(TDS.PREMIUMUSD) 
				FROM         
					EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS INNER JOIN
					EDW_PREPROD.dbo.MAP_TIME  TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE ='12/31/9999' INNER JOIN
					EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID
				where MAP_POLICY.PLCY_NBR = @v_PLCY_NBR and TIME_ACCOUNT_PERIOD.MONTH_CODE <= replace(@v_accounting_period,'/','M')
				GROUP BY TDS.COVERAGE
				order by 2 desc,1 desc
				if @v_gc_alloc_coverage is null
				BEGIN
					If ISNULL(@MasterAffiliateFlag,'*') = 'S'
					BEGIN
						SET @v_gc_alloc_coverage = 'PREMOPS'
					END
				ELSE	
					BEGIN
						SET @v_log_message = 'Unable to determine top coverage premium for policy: ' + @v_PLCY_NBR
						GOTO ALLOCATEWRITELOG
					END
				END
			END

		IF @v_gc_alloc_coverage = 'PREMOPS'
		BEGIN
			GOTO ALLOCATE_GENCAS_PREMOPS
		END

		IF @v_gc_alloc_coverage = 'PRODUCTS'
		BEGIN
			GOTO ALLOCATE_GENCAS_PRODUCTS
		END

		IF @v_gc_alloc_coverage = 'AUTO'
		BEGIN
			GOTO ALLOCATE_GENCAS_AUTO
		END

		SET @v_log_message = 'Invalid gc premium coverage type: ' + @v_gc_alloc_coverage
		
		GOTO ALLOCATEWRITELOG

    ALLOCATE_GENCAS_PREMOPS:

		if @POLICY_SOURCE = 'DRAGON'
			BEGIN
				SELECT @v_attach = SUBPREMOPSATTACH,
					   @v_primary_limit = SUBPREMOPSPRIMARYLIMIT
					FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
					where SUBID = @v_subid
			END
		ELSE
			BEGIN
				SET @v_attach = @Occurrence_Attachment_USD
				SET @v_primary_limit = 1000000
			END

		IF @v_attach is null
			BEGIN
				SET @v_log_message = 'Unable to find premops attachment for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		IF @v_primary_limit is null or (@v_primary_limit = 0 and @v_attach < @v_layer1_ceiling)
			BEGIN
				SET @v_log_message = 'Unable to find premops primary limit for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		If @Occurrence_Limit_USD + @v_primary_limit + @v_attach <= @v_layer1_ceiling + @v_primary_limit
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		If @v_attach + @v_primary_limit >= @v_layer1_ceiling + @v_primary_limit
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @v_gc_alloc_coverage)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find premops ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_table1_pct=isnull(number1,0),@v_premops_table2_pct=isnull(number2,0),@v_premops_table3_pct=isnull(number3,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Tables')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps severity weight pcts for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		if @v_premops_table1_pct + @v_premops_table2_pct + @v_premops_table3_pct <> 100
		BEGIN
			SET @v_log_message = 'PremOps severity weight pcts do not add to 100% for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_state_groupA_pct=isnull(number1,0),@v_premops_state_groupB_pct=isnull(number2,0),@v_premops_state_groupC_pct=isnull(number3,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - State Groups')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps state group pcts for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_CA_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - California')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps CA pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_FL_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Florida')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps FL pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_IL_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Illinois')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps IL pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_IN_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Indiana')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps IN pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_MA_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Massachusetts')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps MA pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_MI_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Michigan')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps MI pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_NJ_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - New Jersey')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps NJ pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_NY_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - New York')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps NY pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_NC_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - North Carolina')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps NC pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_OH_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Ohio')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps OH pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_PA_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Pennsylvania')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps PA pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_TX_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Texas')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps TX pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_VA_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Virginia')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps VA pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_premops_WI_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Wisconsin')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get PremOps WI pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		SET @v_premops_CW_pct = 100 - @v_premops_state_groupA_pct -
                                      @v_premops_state_groupB_pct -
                                      @v_premops_state_groupC_pct -
                                      @v_premops_CA_pct -
                                      @v_premops_FL_pct -
                                      @v_premops_IL_pct -
                                      @v_premops_IN_pct -
                                      @v_premops_MA_pct -
                                      @v_premops_MI_pct -
                                      @v_premops_NJ_pct -
                                      @v_premops_NY_pct -
                                      @v_premops_NC_pct -
                                      @v_premops_OH_pct -
                                      @v_premops_PA_pct -
                                      @v_premops_TX_pct -
                                      @v_premops_VA_pct -
                                      @v_premops_WI_pct

		if @v_premops_CW_pct < 0
		BEGIN
			SET @v_log_message = 'PremOps state weight pcts greater than 100% for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END
		
		SET @v_las_limit_type = 0

    ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP:

		SET @v_las_limit_type = @v_las_limit_type + 1

		SET @v_las_limit =
			CASE @v_las_limit_type
				when 1 then @Occurrence_Limit_USD + @v_primary_limit + @v_attach
				when 2 then @v_layer1_ceiling + @v_primary_limit
				when 3 then @v_attach + @v_primary_limit
		END

		SET @v_las_value = 0
		
		SET @v_prem_ops_sw_type = 0

    ALLOCATE_GENCAS_PREMOPS_LOOKUP_LOOP:

		SET @v_prem_ops_sw_type = @v_prem_ops_sw_type + 1

		IF @v_prem_ops_sw_type = 55
			GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_DONE
		
		IF @v_prem_ops_sw_type = 1 and @v_premops_state_groupA_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_A_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_state_groupA_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 2 and @v_premops_state_groupA_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_A_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_state_groupA_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 3 and @v_premops_state_groupA_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_A_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_state_groupA_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 4 and @v_premops_state_groupB_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_B_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_state_groupB_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 5 and @v_premops_state_groupB_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_B_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_state_groupB_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 6 and @v_premops_state_groupB_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_B_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_state_groupB_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 7 and @v_premops_state_groupC_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_C_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_state_groupC_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 8 and @v_premops_state_groupC_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_C_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_state_groupC_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 9 and @v_premops_state_groupC_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_Group_C_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_state_groupC_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 10 and @v_premops_CA_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_CA_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_CA_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 11 and @v_premops_CA_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_CA_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_CA_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 12 and @v_premops_CA_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_CA_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_CA_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 13 and @v_premops_FL_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_FL_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_FL_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 14 and @v_premops_FL_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_FL_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_FL_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 15 and @v_premops_FL_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_FL_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_FL_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 16 and @v_premops_IL_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_IL_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_IL_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 17 and @v_premops_IL_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_IL_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_IL_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 18 and @v_premops_IL_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_IL_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_IL_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 19 and @v_premops_IN_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_IN_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_IN_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 20 and @v_premops_IN_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_IN_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_IN_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 21 and @v_premops_IN_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_IN_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_IN_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 22 and @v_premops_MA_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_MA_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_MA_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 23 and @v_premops_MA_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_MA_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_MA_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 24 and @v_premops_MA_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_MA_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_MA_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 25 and @v_premops_MI_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_MI_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_MI_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 26 and @v_premops_MI_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_MI_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_MI_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 27 and @v_premops_MI_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_MI_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_MI_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 28 and @v_premops_NJ_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NJ_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_NJ_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 29 and @v_premops_NJ_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NJ_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_NJ_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 30 and @v_premops_NJ_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NJ_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_NJ_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 31 and @v_premops_NY_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NY_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_NY_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 32 and @v_premops_NY_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NY_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_NY_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 33 and @v_premops_NY_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NY_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_NY_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 34 and @v_premops_NC_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NC_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_NC_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 35 and @v_premops_NC_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NC_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_NC_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 36 and @v_premops_NC_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_NC_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_NC_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 37 and @v_premops_OH_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_OH_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_OH_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 38 and @v_premops_OH_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_OH_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_OH_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 39 and @v_premops_OH_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_OH_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_OH_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 40 and @v_premops_PA_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_PA_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_PA_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 41 and @v_premops_PA_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_PA_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_PA_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 42 and @v_premops_PA_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_PA_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_PA_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 43 and @v_premops_TX_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_TX_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_TX_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 44 and @v_premops_TX_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_TX_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_TX_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 45 and @v_premops_TX_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_TX_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_TX_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 46 and @v_premops_VA_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_VA_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_VA_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 47 and @v_premops_VA_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_VA_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_VA_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 48 and @v_premops_VA_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_VA_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_VA_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 49 and @v_premops_WI_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_WI_table'
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_WI_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 50 and @v_premops_WI_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_WI_table'
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_WI_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 51 and @v_premops_WI_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = 'PO_WI_table'
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_WI_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 52 and @v_premops_CW_pct <> 0 and @v_premops_table1_pct <> 0
			BEGIN
				SET @v_state_group = NULL
				SET @v_prem_ops_table_number = 1
				SET @v_pct1 = @v_premops_CW_pct
				SET @v_pct2 = @v_premops_table1_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 53 and @v_premops_CW_pct <> 0 and @v_premops_table2_pct <> 0
			BEGIN
				SET @v_state_group = NULL
				SET @v_prem_ops_table_number = 2
				SET @v_pct1 = @v_premops_CW_pct
				SET @v_pct2 = @v_premops_table2_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		IF @v_prem_ops_sw_type = 54 and @v_premops_CW_pct <> 0 and @v_premops_table3_pct <> 0
			BEGIN
				SET @v_state_group = NULL
				SET @v_prem_ops_table_number = 3
				SET @v_pct1 = @v_premops_CW_pct
				SET @v_pct2 = @v_premops_table3_pct
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC
			END
		
		GOTO ALLOCATE_GENCAS_PREMOPS_LOOKUP_LOOP
				
    ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_CALC:

		SET @v_las_lookup = edw_preprod.dbo.get_gc_premops_las_value(@v_table_id,@v_state_group,@v_prem_ops_table_number,@v_las_limit)

		IF ISNULL(@v_las_lookup,0) = 0
			BEGIN
				IF @v_state_group is null
					BEGIN
						SET @v_id = 'PO_CW_table_' + CAST(@v_prem_ops_table_number as CHAR(1))
					END
				ELSE
					BEGIN
						SET @v_id = @v_state_group + '_' + CAST(@v_prem_ops_table_number as CHAR(1))
					END
				SET @v_log_message = 'Unable to find ' + @v_id + ' las value: ' + cast(@v_las_limit as varchar(40)) + ' subid: ' + CAST(@v_subid as varchar(20))
				GOTO ALLOCATEWRITELOG
			END

		SET @v_las_calc = (@v_las_lookup*@v_pct1*@v_pct2)/10000
		SET @v_las_value = @v_las_value + @v_las_calc

		GOTO ALLOCATE_GENCAS_PREMOPS_LOOKUP_LOOP

    ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP_DONE:

		IF @v_las_limit_type = 1
			BEGIN
				SET @v_limit_plus_att_las = @v_las_value
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP
			END

		IF @v_las_limit_type = 2
			BEGIN
				SET @v_retention_las = @v_las_value
				GOTO ALLOCATE_GENCAS_PREMOPS_LIMIT_LOOP
			END

		SET @v_attach_las = @v_las_value

		GOTO ALLOCATE_GENCAS_USING_LAS_VALUES

    ALLOCATE_GENCAS_PRODUCTS:

		if @POLICY_SOURCE = 'DRAGON'
			BEGIN
				SELECT @v_attach = SUBPRODUCTSATTACH,
					   @v_primary_limit = SUBPRODUCTSPRIMARYLIMIT
					FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
					where SUBID = @v_subid
			END
		ELSE
			BEGIN
				SET @v_attach = @Occurrence_Attachment_USD
				SET @v_primary_limit = 1000000
			END

		IF @v_attach is null
			BEGIN
				SET @v_log_message = 'Unable to find products attachment for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		IF @v_primary_limit is null or (@v_primary_limit = 0 and @v_attach < @v_layer1_ceiling)
			BEGIN
				SET @v_log_message = 'Unable to find products primary limit for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		If @Occurrence_Limit_USD + @v_primary_limit + @v_attach <= @v_layer1_ceiling + @v_primary_limit
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		If @v_attach + @v_primary_limit >= @v_layer1_ceiling + @v_primary_limit
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @v_gc_alloc_coverage)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find products ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_products_tableA_pct=isnull(number1,0),@v_products_tableB_pct=isnull(number2,0),@v_products_tableC_pct=isnull(number3,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - Products - Tables')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get Products severity weight pcts for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		if @v_products_tableA_pct + @v_products_tableB_pct + @v_products_tableC_pct <> 100
		BEGIN
			SET @v_log_message = 'Products severity weight pcts do not add to 100% for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		SET @v_las_limit_type = 0

    ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP:

		SET @v_las_limit_type = @v_las_limit_type + 1

		SET @v_las_limit =
			CASE @v_las_limit_type
				when 1 then @Occurrence_Limit_USD + @v_primary_limit + @v_attach
				when 2 then @v_layer1_ceiling + @v_primary_limit
				when 3 then @v_attach + @v_primary_limit
		END

		SET @v_las_value = 0
		
		SET @v_products_sw_type = 0

    ALLOCATE_GENCAS_PRODUCTS_LOOKUP_LOOP:

		SET @v_products_sw_type = @v_products_sw_type + 1

		IF @v_products_sw_type = 4
			GOTO ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP_DONE
		
		IF @v_products_sw_type = 1 and @v_products_tableA_pct <> 0
			BEGIN
				SET @v_exposure_name = 'Products_table_A'
				SET @v_pct1 = @v_products_tableA_pct
				GOTO ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP_CALC
			END
		
		IF @v_products_sw_type = 2 and @v_products_tableB_pct <> 0
			BEGIN
				SET @v_exposure_name = 'Products_table_B'
				SET @v_pct1 = @v_products_tableB_pct
				GOTO ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP_CALC
			END
		
		IF @v_products_sw_type = 3 and @v_products_tableC_pct <> 0
			BEGIN
				SET @v_exposure_name = 'Products_table_C'
				SET @v_pct1 = @v_products_tableC_pct
				GOTO ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP_CALC
			END
		
		GOTO ALLOCATE_GENCAS_PRODUCTS_LOOKUP_LOOP
				
    ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP_CALC:

		SET @v_las_lookup = edw_preprod.dbo.get_gc_products_las_value(@v_table_id,@v_exposure_name,@v_las_limit)

		IF ISNULL(@v_las_lookup,0) = 0
			BEGIN
				SET @v_log_message = 'Unable to find ' + @v_exposure_name + ' las value: ' + cast(@v_las_limit as varchar(40)) + ' subid: ' + CAST(@v_subid as varchar(20))
				GOTO ALLOCATEWRITELOG
			END

		SET @v_las_calc = (@v_las_lookup*@v_pct1)/100
		SET @v_las_value = @v_las_value + @v_las_calc

		GOTO ALLOCATE_GENCAS_PRODUCTS_LOOKUP_LOOP

    ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP_DONE:

		IF @v_las_limit_type = 1
			BEGIN
				SET @v_limit_plus_att_las = @v_las_value
				GOTO ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP
			END

		IF @v_las_limit_type = 2
			BEGIN
				SET @v_retention_las = @v_las_value
				GOTO ALLOCATE_GENCAS_PRODUCTS_LIMIT_LOOP
			END

		SET @v_attach_las = @v_las_value

		GOTO ALLOCATE_GENCAS_USING_LAS_VALUES

    ALLOCATE_GENCAS_AUTO:

		if @POLICY_SOURCE = 'DRAGON'
			BEGIN
				SELECT @v_attach = SUBAUTOATTACH,
					   @v_primary_limit = SUBAUTOPRIMARYLIMIT
					FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
					where SUBID = @v_subid
			END
		ELSE
			BEGIN
				SET @v_attach = @Occurrence_Attachment_USD
				SET @v_primary_limit = 1000000
			END

		IF @v_attach is null
			BEGIN
				SET @v_log_message = 'Unable to find auto attachment for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		IF @v_primary_limit is null or (@v_primary_limit = 0 and @v_attach < @v_layer1_ceiling)
			BEGIN
				SET @v_log_message = 'Unable to find auto primary limit for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		If @Occurrence_Limit_USD + @v_primary_limit + @v_attach <= @v_layer1_ceiling + @v_primary_limit
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		If @v_attach + @v_primary_limit >= @v_layer1_ceiling + @v_primary_limit
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @v_gc_alloc_coverage)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find auto ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_auto_LightMed_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - Auto - Light & Medium')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get Auto Light & Medium severity weight pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_auto_Heavy_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - Auto - Heavy')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get Auto Heavy severity weight pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_auto_ExtHeavy_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - Auto - Extra Heavy')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get Auto Extra Heavy severity weight pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_auto_AllOthers_pct=isnull(number1,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - Auto - All Other')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get Auto All Other severity weight pct for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		if @v_auto_LightMed_pct + @v_auto_Heavy_pct + @v_auto_ExtHeavy_pct + @v_auto_AllOthers_pct <> 100
		BEGIN
			SET @v_log_message = 'Auto severity weight pcts do not add to 100% for subid:: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_auto_state_group1_pct=isnull(number1,0),@v_auto_state_group2_pct=isnull(number2,0),@v_auto_state_group3_pct=isnull(number3,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Auto Groups 1-3')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get Auto state groups 1-3 pcts for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		select @v_recfound=recfound,@v_auto_state_group4_pct=isnull(number1,0),@v_auto_state_group5_pct=isnull(number2,0),@v_auto_state_group6_pct=isnull(number3,0)
		from EDW_PREPROD.dbo.LookUpDW_POLICY_1TOM(@v_subid,'S&W - PremOps - Auto Groups 4-6')

		if @v_recfound = 'N' and @TREATY_ID > 66
		BEGIN
			SET @v_log_message = 'Unable to get Auto state groups 4-6 pcts for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END

		SET @v_auto_CW_pct = 100 - @v_auto_state_group1_pct -
                                   @v_auto_state_group2_pct -
                                   @v_auto_state_group3_pct -
                                   @v_auto_state_group4_pct -
                                   @v_auto_state_group5_pct -
                                   @v_auto_state_group6_pct

		if @v_auto_CW_pct < 0
		BEGIN
			SET @v_log_message = 'Auto state weight pcts greater than 100% for subid: ' + CAST(@v_subid as varchar(20))
			GOTO ALLOCATEWRITELOG
		END
		
		SET @v_las_limit_type = 0

    ALLOCATE_GENCAS_AUTO_LIMIT_LOOP:

		SET @v_las_limit_type = @v_las_limit_type + 1

		SET @v_las_limit =
			CASE @v_las_limit_type
				when 1 then @Occurrence_Limit_USD + @v_primary_limit + @v_attach
				when 2 then @v_layer1_ceiling + @v_primary_limit
				when 3 then @v_attach + @v_primary_limit
		END

		SET @v_las_value = 0
		
		SET @v_auto_sw_type = 0

    ALLOCATE_GENCAS_AUTO_LOOKUP_LOOP:

		SET @v_auto_sw_type = @v_auto_sw_type + 1

		IF @v_auto_sw_type = 29
			GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_DONE

		IF @v_auto_sw_type = 1 and @v_auto_state_group1_pct <> 0 and @v_auto_LightMed_pct <> 0
			BEGIN
				SET @v_auto_state_group = 1
				SET @v_exposure_name = 'Light_Med'
				SET @v_pct1 = @v_auto_state_group1_pct
				SET @v_pct2 = @v_auto_LightMed_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 2 and @v_auto_state_group1_pct <> 0 and @v_auto_Heavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 1
				SET @v_exposure_name = 'Heavy'
				SET @v_pct1 = @v_auto_state_group1_pct
				SET @v_pct2 = @v_auto_Heavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 3 and @v_auto_state_group1_pct <> 0 and @v_auto_ExtHeavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 1
				SET @v_exposure_name = 'ExtHeavy'
				SET @v_pct1 = @v_auto_state_group1_pct
				SET @v_pct2 = @v_auto_ExtHeavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 4 and @v_auto_state_group1_pct <> 0 and @v_auto_AllOthers_pct <> 0
			BEGIN
				SET @v_auto_state_group = 1
				SET @v_exposure_name = 'AllOthers'
				SET @v_pct1 = @v_auto_state_group1_pct
				SET @v_pct2 = @v_auto_AllOthers_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 5 and @v_auto_state_group2_pct <> 0 and @v_auto_LightMed_pct <> 0
			BEGIN
				SET @v_auto_state_group = 2
				SET @v_exposure_name = 'Light_Med'
				SET @v_pct1 = @v_auto_state_group2_pct
				SET @v_pct2 = @v_auto_LightMed_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 6 and @v_auto_state_group2_pct <> 0 and @v_auto_Heavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 2
				SET @v_exposure_name = 'Heavy'
				SET @v_pct1 = @v_auto_state_group2_pct
				SET @v_pct2 = @v_auto_Heavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 7 and @v_auto_state_group2_pct <> 0 and @v_auto_ExtHeavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 2
				SET @v_exposure_name = 'ExtHeavy'
				SET @v_pct1 = @v_auto_state_group2_pct
				SET @v_pct2 = @v_auto_ExtHeavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 8 and @v_auto_state_group2_pct <> 0 and @v_auto_AllOthers_pct <> 0
			BEGIN
				SET @v_auto_state_group = 2
				SET @v_exposure_name = 'AllOthers'
				SET @v_pct1 = @v_auto_state_group2_pct
				SET @v_pct2 = @v_auto_AllOthers_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 9 and @v_auto_state_group3_pct <> 0 and @v_auto_LightMed_pct <> 0
			BEGIN
				SET @v_auto_state_group = 3
				SET @v_exposure_name = 'Light_Med'
				SET @v_pct1 = @v_auto_state_group3_pct
				SET @v_pct2 = @v_auto_LightMed_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 10 and @v_auto_state_group3_pct <> 0 and @v_auto_Heavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 3
				SET @v_exposure_name = 'Heavy'
				SET @v_pct1 = @v_auto_state_group3_pct
				SET @v_pct2 = @v_auto_Heavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 11 and @v_auto_state_group3_pct <> 0 and @v_auto_ExtHeavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 3
				SET @v_exposure_name = 'ExtHeavy'
				SET @v_pct1 = @v_auto_state_group3_pct
				SET @v_pct2 = @v_auto_ExtHeavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 12 and @v_auto_state_group3_pct <> 0 and @v_auto_AllOthers_pct <> 0
			BEGIN
				SET @v_auto_state_group = 3
				SET @v_exposure_name = 'AllOthers'
				SET @v_pct1 = @v_auto_state_group3_pct
				SET @v_pct2 = @v_auto_AllOthers_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 13 and @v_auto_state_group4_pct <> 0 and @v_auto_LightMed_pct <> 0
			BEGIN
				SET @v_auto_state_group = 4
				SET @v_exposure_name = 'Light_Med'
				SET @v_pct1 = @v_auto_state_group4_pct
				SET @v_pct2 = @v_auto_LightMed_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 14 and @v_auto_state_group4_pct <> 0 and @v_auto_Heavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 4
				SET @v_exposure_name = 'Heavy'
				SET @v_pct1 = @v_auto_state_group4_pct
				SET @v_pct2 = @v_auto_Heavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 15 and @v_auto_state_group4_pct <> 0 and @v_auto_ExtHeavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 4
				SET @v_exposure_name = 'ExtHeavy'
				SET @v_pct1 = @v_auto_state_group4_pct
				SET @v_pct2 = @v_auto_ExtHeavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 16 and @v_auto_state_group4_pct <> 0 and @v_auto_AllOthers_pct <> 0
			BEGIN
				SET @v_auto_state_group = 4
				SET @v_exposure_name = 'AllOthers'
				SET @v_pct1 = @v_auto_state_group4_pct
				SET @v_pct2 = @v_auto_AllOthers_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 17 and @v_auto_state_group5_pct <> 0 and @v_auto_LightMed_pct <> 0
			BEGIN
				SET @v_auto_state_group = 5
				SET @v_exposure_name = 'Light_Med'
				SET @v_pct1 = @v_auto_state_group5_pct
				SET @v_pct2 = @v_auto_LightMed_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 18 and @v_auto_state_group5_pct <> 0 and @v_auto_Heavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 5
				SET @v_exposure_name = 'Heavy'
				SET @v_pct1 = @v_auto_state_group5_pct
				SET @v_pct2 = @v_auto_Heavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 19 and @v_auto_state_group5_pct <> 0 and @v_auto_ExtHeavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 5
				SET @v_exposure_name = 'ExtHeavy'
				SET @v_pct1 = @v_auto_state_group5_pct
				SET @v_pct2 = @v_auto_ExtHeavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 20 and @v_auto_state_group5_pct <> 0 and @v_auto_AllOthers_pct <> 0
			BEGIN
				SET @v_auto_state_group = 5
				SET @v_exposure_name = 'AllOthers'
				SET @v_pct1 = @v_auto_state_group5_pct
				SET @v_pct2 = @v_auto_AllOthers_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 21 and @v_auto_state_group6_pct <> 0 and @v_auto_LightMed_pct <> 0
			BEGIN
				SET @v_auto_state_group = 6
				SET @v_exposure_name = 'Light_Med'
				SET @v_pct1 = @v_auto_state_group6_pct
				SET @v_pct2 = @v_auto_LightMed_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 22 and @v_auto_state_group6_pct <> 0 and @v_auto_Heavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 6
				SET @v_exposure_name = 'Heavy'
				SET @v_pct1 = @v_auto_state_group6_pct
				SET @v_pct2 = @v_auto_Heavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 23 and @v_auto_state_group6_pct <> 0 and @v_auto_ExtHeavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 6
				SET @v_exposure_name = 'ExtHeavy'
				SET @v_pct1 = @v_auto_state_group6_pct
				SET @v_pct2 = @v_auto_ExtHeavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 24 and @v_auto_state_group6_pct <> 0 and @v_auto_AllOthers_pct <> 0
			BEGIN
				SET @v_auto_state_group = 6
				SET @v_exposure_name = 'AllOthers'
				SET @v_pct1 = @v_auto_state_group6_pct
				SET @v_pct2 = @v_auto_AllOthers_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 25 and @v_auto_CW_pct <> 0 and @v_auto_LightMed_pct <> 0
			BEGIN
				SET @v_auto_state_group = 0
				SET @v_exposure_name = 'Light_Med'
				SET @v_pct1 = @v_auto_CW_pct
				SET @v_pct2 = @v_auto_LightMed_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 26 and @v_auto_CW_pct <> 0 and @v_auto_Heavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 0
				SET @v_exposure_name = 'Heavy'
				SET @v_pct1 = @v_auto_CW_pct
				SET @v_pct2 = @v_auto_Heavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 27 and @v_auto_CW_pct <> 0 and @v_auto_ExtHeavy_pct <> 0
			BEGIN
				SET @v_auto_state_group = 0
				SET @v_exposure_name = 'ExtHeavy'
				SET @v_pct1 = @v_auto_CW_pct
				SET @v_pct2 = @v_auto_ExtHeavy_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		IF @v_auto_sw_type = 28 and @v_auto_CW_pct <> 0 and @v_auto_AllOthers_pct <> 0
			BEGIN
				SET @v_auto_state_group = 0
				SET @v_exposure_name = 'AllOthers'
				SET @v_pct1 = @v_auto_CW_pct
				SET @v_pct2 = @v_auto_AllOthers_pct
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC
			END
		
		GOTO ALLOCATE_GENCAS_AUTO_LOOKUP_LOOP

    ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_CALC:

		SET @v_las_lookup = edw_preprod.dbo.get_gc_auto_las_value(@v_table_id,@v_auto_state_group,@v_exposure_name,@v_las_limit)

		IF ISNULL(@v_las_lookup,0) = 0
			BEGIN
				SET @v_id = 'Auto_Grp' + cast(@v_auto_state_group as CHAR(1)) + '_' + @v_exposure_name
				SET @v_log_message = 'Unable to find ' + @v_id + ' las value: ' + cast(@v_las_limit as varchar(40)) + ' subid: ' + CAST(@v_subid as varchar(20))
				GOTO ALLOCATEWRITELOG
			END

		SET @v_las_calc = (@v_las_lookup*@v_pct1*@v_pct2)/10000
		SET @v_las_value = @v_las_value + @v_las_calc

		GOTO ALLOCATE_GENCAS_AUTO_LOOKUP_LOOP

    ALLOCATE_GENCAS_AUTO_LIMIT_LOOP_DONE:

		IF @v_las_limit_type = 1
			BEGIN
				SET @v_limit_plus_att_las = @v_las_value
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP
			END

		IF @v_las_limit_type = 2
			BEGIN
				SET @v_retention_las = @v_las_value
				GOTO ALLOCATE_GENCAS_AUTO_LIMIT_LOOP
			END

		SET @v_attach_las = @v_las_value

    ALLOCATE_GENCAS_USING_LAS_VALUES:

		SET @v_las_pct_numerator = @v_limit_plus_att_las - @v_retention_las
		SET @v_las_pct_denominator = @v_limit_plus_att_las - @v_attach_las
		SET @v_las_pct = @v_las_pct_numerator / convert(float,@v_las_pct_denominator)
		
		SET @v_layer2_premium_usd = Round(@AcctPremUSD * @v_las_pct,2)
		SET @v_layer2_premium_orig = Round(@AcctPremOrig * @v_las_pct,2)

		SET @v_layer1_premium_usd = @AcctPremUSD - @v_layer2_premium_usd
		SET @v_layer1_premium_orig = @AcctPremOrig - @v_layer2_premium_orig

		GOTO ALLOCATEINSERT
        
    ALLOCATE_GENCAS2:

		-- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

		IF @COVERAGE = 'TERRORISM'
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0
		BEGIN
			SET @v_log_message = 'Invalid Occurrence_Limit_USD: ' + convert(varchar(40),@Occurrence_Limit_USD)
			GOTO ALLOCATEWRITELOG
		END
		
		IF @COVERAGE = 'AUTO'
			BEGIN
				SELECT @v_ACOSubjectPemium = isnull(sum(LAYER1_PRM),0)
				FROM SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
				where darwin_trx_id = @DARWIN_TRX_ID
			END
		ELSE
			BEGIN
				SET @v_ACOSubjectPemium = 0
			END

		IF @COVERAGE = 'AUTO'
			BEGIN
				SELECT @v_FacPemiumUSD  = isnull(sum(RS.CEDEDPREMIUMUSD),0),
				       @v_FacPemiumOrig = isnull(sum(RS.CEDEDPREMIUM),0)
				FROM    EDW_PREPROD.WHSUSR.RS_Direct_Underwriting RS
				        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP_POL ON RS.DIRECT_MSTR_PLCY_OID = MP_POL.BE_ID
				        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI MP_RI ON RS.CEDED_MSTR_PLCY_OID = MP_RI.BE_ID
				where MP_POL.plcy_nbr = @v_PLCY_NBR
				and RS.darwin_trx_id = @DARWIN_TRX_ID
				and RS.coverage = @COVERAGE
      			and MP_RI.plcy_type_name in ('Fac Proportional','FAC Non Proportional')
			END
		ELSE
			BEGIN
				SET @v_FacPemiumUSD = 0
				SET @v_FacPemiumOrig = 0
			END

		SET @v_totalgc_Occurrence_Limit_USD = @Occurrence_Limit_USD

		If isnull(@STACKED,'No') <> 'Yes'
			BEGIN
				GOTO ALLOCATE_GENCAS2_CHECK_LIMIT
			END 

		if @STACKED_OVER_PLCY_NBR is null
			BEGIN
				SET @v_stacked_plcy_nbr = @v_PLCY_NBR
				GOTO ALLOCATE_GENCAS2_GET_STACKED_LIMIT2
			END 

		SET @v_gc_limit_lookup_plcy_nbr = @STACKED_OVER_PLCY_NBR

    ALLOCATE_GENCAS2_GET_STACKED_LIMIT1:

		SET @v_stacked_plcy_nbr = NULL

		SELECT @v_stacked_plcy_nbr = MAP_POLICY.PLCY_NBR,
		       @v_stacked_Occurrence_Limit_USD = isnull(CONVERT(DECIMAL(30, 2),SECT_DET.OCC_LIMIT * SECT_DET.OCC_EXCH_RT),0)

		FROM         
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT_DET ON MAP_POLICY.PLCY_SECT_DET = SECT_DET.BE_ID AND SECT_DET.END_DATE = '12/31/9999'

		WHERE MAP_POLICY.PLCY_NBR = @v_gc_limit_lookup_plcy_nbr
		and MAP_POLICY.MSTR_PLCY_NAME_2 <> 'Not classified at this level'
		and MAP_POLICY.MSTR_PLCY_NAME_3 = 'Not classified at this level'

		if @v_stacked_plcy_nbr is null
		BEGIN
			SET @v_log_message = 'Unable to find gc stacked policy limit1: ' + @v_gc_limit_lookup_plcy_nbr
			GOTO ALLOCATEWRITELOG
		END

		SET @v_totalgc_Occurrence_Limit_USD = @v_totalgc_Occurrence_Limit_USD + @v_stacked_Occurrence_Limit_USD

		SET @v_gc_limit_lookup_plcy_nbr = NULL

		SELECT @v_gc_limit_lookup_plcy_nbr = STACKED_OVER_PLCY_NBR
		FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
		where PLCY_NBR = @v_stacked_plcy_nbr

		if @v_gc_limit_lookup_plcy_nbr is not null
			BEGIN
				GOTO ALLOCATE_GENCAS2_GET_STACKED_LIMIT1
			END 

		SET @v_stacked_plcy_nbr = @v_PLCY_NBR

    ALLOCATE_GENCAS2_GET_STACKED_LIMIT2:

		SET @v_gc_limit_lookup_plcy_nbr = NULL

		SELECT @v_gc_limit_lookup_plcy_nbr = PLCY_NBR
		FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
		where STACKED_OVER_PLCY_NBR = @v_stacked_plcy_nbr

		if @v_gc_limit_lookup_plcy_nbr is null
			BEGIN
				GOTO ALLOCATE_GENCAS2_CHECK_LIMIT
			END 

		SET @v_stacked_plcy_nbr = NULL

		SELECT @v_stacked_plcy_nbr = MAP_POLICY.PLCY_NBR,
		       @v_stacked_Occurrence_Limit_USD = isnull(CONVERT(DECIMAL(30, 2),SECT_DET.OCC_LIMIT * SECT_DET.OCC_EXCH_RT),0)

		FROM         
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT_DET ON MAP_POLICY.PLCY_SECT_DET = SECT_DET.BE_ID AND SECT_DET.END_DATE = '12/31/9999'

		WHERE MAP_POLICY.PLCY_NBR = @v_gc_limit_lookup_plcy_nbr
		and MAP_POLICY.MSTR_PLCY_NAME_2 <> 'Not classified at this level'
		and MAP_POLICY.MSTR_PLCY_NAME_3 = 'Not classified at this level'

		if @v_stacked_plcy_nbr is null
		BEGIN
			SET @v_log_message = 'Unable to find gc stacked policy limit2: ' + @v_gc_limit_lookup_plcy_nbr
			GOTO ALLOCATEWRITELOG
		END

		SET @v_totalgc_Occurrence_Limit_USD = @v_totalgc_Occurrence_Limit_USD + @v_stacked_Occurrence_Limit_USD

		GOTO ALLOCATE_GENCAS2_GET_STACKED_LIMIT2

    ALLOCATE_GENCAS2_CHECK_LIMIT:

		If @v_totalgc_Occurrence_Limit_USD < @LAYER1_CEILING 
			BEGIN
				SET @v_layer1_premium_usd = @AcctPremUSD - @v_ACOSubjectPemium + @v_FacPemiumUSD
				SET @v_layer1_premium_orig = @AcctPremOrig - round(@v_ACOSubjectPemium / @ExchangeRate,2) + @v_FacPemiumOrig
			END
		ELSE
			BEGIN
				SET @v_layer2_premium_usd = @AcctPremUSD - @v_ACOSubjectPemium + @v_FacPemiumUSD
				SET @v_layer2_premium_orig = @AcctPremOrig - round(@v_ACOSubjectPemium / @ExchangeRate,2) + @v_FacPemiumOrig
			END

		GOTO ALLOCATEINSERT

    ALLOCATE_PROGPROPXOL:

		-- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		IF not @COVERAGE in ('ALLIED','FIRE','INLAND')
		BEGIN
			GOTO ALLOCATEINSERT
		END

		SET @v_subid = NULL
		SET @v_PROP_STOP_LOSS_IND = NULL
		SET @v_PROP_LIMIT = NULL
		SET @v_TOTAL_PROP_TIV = NULL
		
		SELECT @v_subid = SUBID,
		       @v_PROP_STOP_LOSS_IND = PROP_STOP_LOSS_IND,
		       @v_PROP_LIMIT = PROP_LIMIT,
		       @v_TOTAL_PROP_TIV = TOTAL_PROP_TIV
			FROM EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_VENTURE_COUNTRYCLUB
			where PLCY_NBR = @v_PLCY_NBR

		IF @v_subid is null
			BEGIN
				SET @v_log_message = 'Unable to find country club policy info for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END
			
		if isnull(@v_PROP_STOP_LOSS_IND,'N') = 'Y'
			BEGIN
				SET @v_cc_risk_tiv = @v_PROP_LIMIT
			END
		ELSE
			BEGIN
				SET @v_cc_risk_tiv = @v_TOTAL_PROP_TIV
			END

		IF @v_cc_risk_tiv <= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEINSERT
		END

		set @v_alloc_pct = 0
		set @v_StateGroup = 0

		-- Check to see if policy is in a Tier 1 Wind Zone, if so set @v_StateGroup=1
		SELECT TOP 1 @v_StateGroup=1
		  FROM EDW_PREPROD.aorta.UsRiskProperty rd
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy	
				on att_plcy.plcy_nbr like rd.policynumber + '/%' and 
				convert(DATE,att_plcy.INCEPT__1) = convert(DATE,rd.PolicyEffectiveDate) and
				att_plcy.END_DATE = '12/31/9999'
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL on POL.BE_ID = ATT_PLCY.MSTR_PLCY_CD and POL.prod_cd in ('ALLRISK','CCPKG')
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_ATTACH_PRODCODE TAP on POL.prod_cd = TAP.ProdCode
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE TREATY on TAP.TREATY_ID = TREATY.TREATY_ID and TREATY.TREATY_TYPE = 'Programs Prop XOL'
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL on TREATY.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 1
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_CCPKG_TIER1_WIND_ZONES WZ on TREATY.TREATY_ID = WZ.TREATY_ID and rd.Subdivision = WZ.State and rd.County = WZ.County
		  where 
			rd.FeedInternalId = (select max(x.FeedInternalId) from EDW_PREPROD.aorta.UsRiskProperty x where x.PolicyNumber = rd.PolicyNumber) and 
			rd.TransactionId = 
				(select max(z.TransactionId) 
				from EDW_PREPROD.aorta.UsRiskProperty z
				where z.PolicyNumber = rd.PolicyNumber
				and z.FeedInternalId = rd.FeedInternalId
				and z.RiskId = rd.RiskId) and
			POL.INCEPT__1 between TAP.TREATYEFFDATE and TAP.TREATYEXPDATE and
			POL.INCEPT__1 <= @vdtPeriodDate and 
			POL.PLCY_NBR = @PLCY_NBR

		SELECT @v_alloc_pct = Premallocpct
		FROM EDW_PREPROD.dbo.LOOKUP_CCPKG_ALLOC_PCT
		where TREATY_ID = @TREATY_ID
		and LAYER_NUM = 1
		and StateGroup = @v_StateGroup
		and @v_cc_risk_tiv between Limit1 and Limit2

		if @v_alloc_pct = 0
			BEGIN
				SET @v_log_message = 'Unable to find country club layer 1 rate for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		SET @v_layer2_premium_usd = round(@AcctPremUSD*@v_alloc_pct,2)
		SET @v_layer2_premium_orig = round(@AcctPremOrig*@v_alloc_pct,2)

		IF @v_cc_risk_tiv <= @v_layer2_ceiling
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD - @v_layer2_premium_usd
			SET @v_layer1_premium_orig = @AcctPremOrig - @v_layer2_premium_orig
			GOTO ALLOCATEINSERT
		END

		set @v_alloc_pct = 0

		SELECT @v_alloc_pct = Premallocpct
		FROM EDW_PREPROD.dbo.LOOKUP_CCPKG_ALLOC_PCT
		where TREATY_ID = @TREATY_ID
		and LAYER_NUM = 2
		and StateGroup = @v_StateGroup
		and @v_cc_risk_tiv between Limit1 and Limit2

		if @v_alloc_pct = 0
			BEGIN
				SET @v_log_message = 'Unable to find country club layer 2 rate for: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END

		SET @v_layer3_premium_usd = round(@AcctPremUSD*@v_alloc_pct,2)
		SET @v_layer3_premium_orig = round(@AcctPremOrig*@v_alloc_pct,2)

		SET @v_layer1_premium_usd = @AcctPremUSD - @v_layer2_premium_usd - @v_layer3_premium_usd
		SET @v_layer1_premium_orig = @AcctPremOrig - @v_layer2_premium_orig - @v_layer3_premium_orig

		GOTO ALLOCATEINSERT

     ALLOCATE_MEDICAL_VARQS:

         -- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

        --for stacked policies find limit2 and add for limit1
		--for non-stacked policies use limit1
		if @STACKED='Yes' 
		   begin
		      SET @v_stacked_pol_limit = NULL

			  SELECT @v_stacked_pol_limit = convert(decimal(20,2),SUBLIMIT1)
              FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
              where PLCY_NBR = @STACKED_OVER_PLCY_NBR	

			  IF @v_stacked_pol_limit is null
			  BEGIN
				SET @v_log_message = 'Unable to find darwin policy info for stacked over policy: ' + @STACKED_OVER_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			  END

		       set @v_med_var_limit=@Occurrence_Limit_USD+@v_stacked_pol_limit
		   end
		else
		  begin
		     set @v_med_var_limit=@Occurrence_Limit_USD
		  end

		If @v_med_var_limit > @LAYER4_CEILING
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		If @v_med_var_limit > @LAYER3_CEILING 
		BEGIN
			SET @v_layer4_premium_usd = @AcctPremUSD
			SET @v_layer4_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		If @v_med_var_limit > @LAYER2_CEILING 
		BEGIN
			SET @v_layer3_premium_usd = @AcctPremUSD
			SET @v_layer3_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		SET @v_layer2_premium_usd = @AcctPremUSD
		SET @v_layer2_premium_orig = @AcctPremOrig
		GOTO ALLOCATEINSERT
        
   ALLOCATE_PCASUMBQS:

         -- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

         -- Go to allocations for lob cd C5MGGL
		IF @TRANSACTION_LINE_OF_BUSIN = 'C5MGGL'
		BEGIN
			GOTO ALLOCATE_PCASUMBQS_MechCGL
		END

         -- Cyber premium is not applicable to the treaty
		IF @COVERAGE <> 'GLOCC'
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		SET @v_PCAS_UMB_limit = null

		SELECT @v_PCAS_UMB_limit = convert(decimal(18,0),SUBLIMIT21)
			FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
			where PLCY_NBR = @v_PLCY_NBR;

		if isnull(@v_PCAS_UMB_limit,0) = 0 
		BEGIN
			SET @v_log_message = 'No PCASUMBQS limit found for policy: ' + @PLCY_NBR
			GOTO ALLOCATEWRITELOG
		end

		If @v_PCAS_UMB_limit <= @LAYER1_CEILING 
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @COVERAGE)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		SET @v_alloc_pct = NULL

		select @v_alloc_pct = increase_limit_factor 
			FROM EDW_PREPROD.dbo.LOOKUP_INCREASE_LIMIT_FACTORS
			where table_id = @v_table_id
			and up_to_limit = @v_PCAS_UMB_limit;

		if @v_alloc_pct is null
		BEGIN
			SET @v_log_message = 'No PCASUMBQS ilf found for policy: ' + @PLCY_NBR
			GOTO ALLOCATEWRITELOG
		END

		SET @v_layer2_premium_usd = round(@AcctPremUSD * @v_alloc_pct,2)
		SET @v_layer2_premium_orig = round(@AcctPremOrig * @v_alloc_pct,2)
		SET @v_layer1_premium_usd = @AcctPremUSD - @v_layer2_premium_usd
		SET @v_layer1_premium_orig = @AcctPremOrig - @v_layer2_premium_orig

		GOTO ALLOCATEINSERT
        
   ALLOCATE_PCASUMBQS_MechCGL:

         -- Cyber premium is not applicable to the treaty
		IF @COVERAGE <> 'LIABILITY'
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		SET @v_PCAS_UMB_limit = null

		SELECT @v_PCAS_UMB_limit = convert(decimal(18,0),SUBLIMIT1)
			FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
			where PLCY_NBR = @v_PLCY_NBR;

		if isnull(@v_PCAS_UMB_limit,0) = 0 
		BEGIN
			SET @v_log_message = 'No PCASUMBQS limit found for policy: ' + @PLCY_NBR
			GOTO ALLOCATEWRITELOG
		end

		If @v_PCAS_UMB_limit <= @LAYER1_CEILING 
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @COVERAGE)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		SET @v_alloc_pct = NULL

		select @v_alloc_pct = increase_limit_factor 
			FROM EDW_PREPROD.dbo.LOOKUP_INCREASE_LIMIT_FACTORS
			where table_id = @v_table_id
			and up_to_limit = @v_PCAS_UMB_limit;

		if @v_alloc_pct is null
		BEGIN
			SET @v_log_message = 'No PCASUMBQS ilf found for policy: ' + @PLCY_NBR
			GOTO ALLOCATEWRITELOG
		END

		SET @v_layer2_premium_usd = round(@AcctPremUSD * @v_alloc_pct,2)
		SET @v_layer2_premium_orig = round(@AcctPremOrig * @v_alloc_pct,2)
		SET @v_layer1_premium_usd = @AcctPremUSD - @v_layer2_premium_usd
		SET @v_layer1_premium_orig = @AcctPremOrig - @v_layer2_premium_orig

		GOTO ALLOCATEINSERT
        
   ALLOCATE_K2CISPrimary:

         -- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

		if @Agg_Limit_USD = 0 
		BEGIN
			SET @v_log_message = 'No K2 CIS Primary agg limit found for policy: ' + @PLCY_NBR
			GOTO ALLOCATEWRITELOG
		end

		If @Occurrence_Limit_USD > @Agg_Limit_USD
		BEGIN
			SET @v_log_message = 'K2 CIS Primary occ limit > agg limit for policy: ' + @PLCY_NBR
			GOTO ALLOCATEWRITELOG
		END

		If @Occurrence_Limit_USD <= @LAYER1_CEILING 
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD
			SET @v_layer1_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @COVERAGE)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		SET @v_alloc_pct = NULL

        select @v_alloc_pct = increase_limit_factor 
          FROM EDW_PREPROD.dbo.LOOKUP_INCREASE_LIMIT_FACTORS
          where table_id = @v_table_id
          and up_to_limit = @Occurrence_Limit_USD
          and exposure_value = @Agg_Limit_USD;

		if @v_alloc_pct is null
		BEGIN
			SET @v_log_message = 'No K2 CIS Primary ilf found for policy: ' + @PLCY_NBR
			GOTO ALLOCATEWRITELOG
		END

        SET @v_layer1_premium_usd = round(@AcctPremUSD / (1 + @v_alloc_pct),2)
        SET @v_layer1_premium_orig = round(@AcctPremOrig / (1 + @v_alloc_pct),2)
        SET @v_layer2_premium_usd = @AcctPremUSD - @v_layer1_premium_usd
        SET @v_layer2_premium_orig = @AcctPremOrig - @v_layer1_premium_orig

		GOTO ALLOCATEINSERT
        
    ALLOCATE_PL:

		-- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END
        
		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		IF @Occurrence_Part_Of_USD <= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEINSERT
		END

		SET @v_prod_cd = NULL
		SET @v_table_id = NULL
		
		SELECT @v_DR_PUBLICFLAG = isnull(att_plcy.DR_PUBLICFLAG,'*'),
		       @v_SUBMARKETCAP = att_plcy.SUBMARKETCAP,
		       @v_policytype = isnull(att_plcy.DR,'*'),
		       @v_ded1 = isnull(att_plcy.SUBDED1,0),
		       @v_ded2 = isnull(att_plcy.SUBDED2,0),
		       @v_ded3 = isnull(att_plcy.SUBDED3,0),
		       @v_prod_cd = isnull(mpd.PROD_CD,'*')
			FROM EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd on att_plcy.PLCY_CD = mpd.BE_ID
			where att_plcy.PLCY_NBR = @v_PLCY_NBR

		IF @v_prod_cd is null
			BEGIN
				SET @v_log_message = 'Unable to find pl info for policy: ' + @v_PLCY_NBR
				GOTO ALLOCATEWRITELOG
			END
			
		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, NULL, @v_prod_cd, @COVERAGE)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		SET @v_exposure_name = NULL
		SET @v_exposure_value = NULL
		
		if @v_prod_cd in ('DOBROAD','DOPUB','IDL')
		BEGIN
			if @v_DR_PUBLICFLAG = 'N'
				BEGIN
					SET @v_exposure_name = 'Private'
					SET @v_exposure_value = 0
				END
			ELSE
				BEGIN
					SET @v_exposure_name = 'Mkt Cap'
					SET @v_exposure_value = cast(@v_SUBMARKETCAP as NUMERIC(18,0))
				END
		END
		
		if @v_prod_cd = 'DOPRIV'
		BEGIN
			if @v_DR_PUBLICFLAG = 'Y'
				BEGIN
					SET @v_exposure_name = 'Mkt Cap'
					SET @v_exposure_value = cast(@v_SUBMARKETCAP as NUMERIC(18,0))
				END
			ELSE
				BEGIN
					SET @v_exposure_name = 'Private'
					SET @v_exposure_value = 0
				END
		END
		
		if @v_prod_cd = 'PEO'
		BEGIN
			SET @v_exposure_name = 'Num Employees'
			SELECT @v_exposure_value = cast(EXPVALUE1 as NUMERIC(18,0))
				FROM EDW_PREPROD.dbo.DRG_V_DW_EXPOSURES
				where EDW_PolicyNumber = @v_PLCY_NBR
			IF @v_exposure_value is null
				BEGIN
					SET @v_log_message = 'Unable to find total employees for policy: ' + @v_PLCY_NBR
					GOTO ALLOCATEWRITELOG
				END
		END
		
		if @v_policytype = 'Primary'
			BEGIN
				SET @v_policy_retention =
					CASE @v_prod_cd
						when 'DOPUB' then CONVERT(decimal(20,2),@v_ded3)
						when 'DOPRIV' then CONVERT(decimal(20,2),@v_ded3)
						when 'PEO' then CONVERT(decimal(20,2),@v_ded1)
						when 'RCO' then CONVERT(decimal(20,2),@v_ded1)
						else 0
					END
			END
		ELSE
			BEGIN
				SET @v_policy_retention = ISNULL(@AGG_RETENTION,0)
			END			
		
		if @POLICY_SOURCE <> 'DRAGON'
		BEGIN
			SET @v_policy_retention = @SIR_USD
		END
		
		SET @v_ceiling1_plus_att_ret_limit = @v_layer1_ceiling + @Occurrence_Attachment_USD + @v_policy_retention

		if @v_layer2_ceiling = 0 or @v_layer2_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = @v_layer2_ceiling + @Occurrence_Attachment_USD + @v_policy_retention
			END
		
		if @v_layer3_ceiling = 0 or @v_layer3_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = @v_layer3_ceiling + @Occurrence_Attachment_USD + @v_policy_retention
			END
		
		SET @v_limit_plus_att_ret_limit = @Occurrence_Part_Of_USD + @Occurrence_Attachment_USD + @v_policy_retention
		SET @v_att_ret_limit = @Occurrence_Attachment_USD + @v_policy_retention

		SET @v_ceiling1_plus_att_ret_ilf = NULL
		SET @v_ceiling2_plus_att_ret_ilf = NULL
		SET @v_ceiling3_plus_att_ret_ilf = NULL
		SET @v_limit_plus_att_ret_ilf = NULL
		SET @v_att_ret_ilf = NULL
		
		SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_ceiling1_plus_att_ret_limit)
		
		if @v_ceiling1_plus_att_ret_ilf is not null
			BEGIN
				SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_ceiling2_plus_att_ret_limit)
				SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_ceiling3_plus_att_ret_limit)
				SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_limit_plus_att_ret_limit)
				SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_att_ret_limit)
			END
		ELSE
			BEGIN
				SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_ceiling1_plus_att_ret_limit)
				SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_ceiling2_plus_att_ret_limit)
				SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_ceiling3_plus_att_ret_limit)
				SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_limit_plus_att_ret_limit)
				SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_att_ret_limit)
			END
		
		if @v_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-10 limit: ' + convert(varchar(40),@v_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_limit_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-11 limit: ' + convert(varchar(40),@v_limit_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling1_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-12 limit: ' + convert(varchar(40),@v_ceiling1_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling2_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-13 limit: ' + convert(varchar(40),@v_ceiling2_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling3_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-14 limit: ' + convert(varchar(40),@v_ceiling3_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		GOTO ALLOCATEUSINGILFS

    ALLOCATE_GlobalPLQS:

		-- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END
        
		IF @Occurrence_Part_Of_USD > @v_layer1_ceiling
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		if @v_prod_dept_code = 'C2'
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		if @v_prod_dept_code = 'C21' and @Occurrence_Part_Of_USD = @v_layer1_ceiling
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END

		SET @v_prod_cd = NULL
		
		SELECT @v_prod_cd = isnull(mpd.PROD_CD,'*')
			FROM EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd on att_plcy.PLCY_CD = mpd.BE_ID
			where att_plcy.PLCY_NBR = @v_PLCY_NBR

		if ISNULL(@v_prod_cd,'*') in ('TECH404','TECHV2','TECHPRIVACY403','TECHTONIC5.0','TECHPRIVACY403SRVS1','TECHPRIVACY403SRVS2','TECHPRIV403SRVSPRO','AWCYB')
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
			GOTO ALLOCATEINSERT
		END
		
		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		GOTO ALLOCATEINSERT

    ALLOCATE_PL_HEALTHCARE:

		IF ISNULL(@AwwFlag,'*') = 'Y' and ISNULL(@MasterAffiliateFlag,'*') in ('A','S') and @TransactionBranchGroup = 'USA'
		BEGIN
			GOTO ALLOCATE_PL
		END

		-- Check reinsuance desigination code to see if transaction applies to treaty
		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END
        
		if @TREATY_TYPE = 'PL Quota Share' and ISNULL(@REINSDESIGNATIONCODE2,'RD101') = 'EXCDO'
		BEGIN
			GOTO ALLOCATEFLAGTRX
		END

		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		if @v_PLCY_NBR = @BINDER_MSTR_PLCY_NBR
		BEGIN
			GOTO ALLOCATE_PL_HC_VENTILATED_CHECK
		END

		SELECT @v_vipr_premium = cast(isnull(sum(Gross_Premium_Paid_This_Time*(Signed_Line_Percent/100)),0) as money)
			FROM EDW_PREPROD.dbo.VIPR_Bordereaux_Premium_Combined
			where Declaration_Reference = @v_PLCY_NBR
			and Original_Currency_Code = @OriginalCurrencyCode

		if @v_vipr_premium = 0
		BEGIN
			GOTO ALLOCATE_PL_HC_VENTILATED_CHECK
		END

		if @POLICY_SOURCE = 'OPENBOX'
			BEGIN
				SET @v_vipr_ExchangeRate = 1 / @ExchangeRate
			END
		ELSE
			BEGIN
				SET @v_vipr_ExchangeRate = @ExchangeRate
			END

		select @v_vipr_min_Occurrence_Limit_USD = isnull(min(round(Sum_Insured_Amount*(Signed_Line_Percent/100)*@v_vipr_ExchangeRate, 2)),0),
		       @v_vipr_max_Occurrence_Limit_USD = isnull(max(round(Sum_Insured_Amount*(Signed_Line_Percent/100)*@v_vipr_ExchangeRate, 2)),0)
			FROM EDW_PREPROD.dbo.VIPR_Bordereaux_Premium_Combined
			  where Declaration_Reference = @v_PLCY_NBR
			  and Original_Currency_Code = @OriginalCurrencyCode
			  and isnull(Gross_Premium_Paid_This_Time,0) <> 0 

		IF @v_vipr_min_Occurrence_Limit_USD > 0 and @v_vipr_max_Occurrence_Limit_USD <= @LAYER1_CEILING
		BEGIN
			GOTO ALLOCATEINSERT
		END

		if @POLICY_SOURCE = 'OPENBOX'
			BEGIN
				GOTO ALLOCATE_PL_HC_OB_RISK_CODES
			END

		if (@AcctPremOrig > 0 and @v_vipr_premium > 0) or (@AcctPremOrig < 0 and @v_vipr_premium < 0)
			BEGIN
				SET @v_vipr_multiplier = 1
			END
		ELSE
			BEGIN
				SET @v_vipr_multiplier = -1
			END

		set @v_vipr_diff_pct = (@AcctPremOrig - (@v_vipr_premium*@v_vipr_multiplier)) / @v_vipr_premium*@v_vipr_multiplier

		if abs(@v_vipr_diff_pct) > .1
		BEGIN
			GOTO ALLOCATE_PL_HC_VENTILATED_CHECK
		END

		DECLARE reins_vipr_cursor CURSOR
		FOR
			select Declaration_Reference
			      ,Insured_Full_Name_or_Company_Name
				  ,Risk_Code
				  ,Section
				  ,Sum_Insured_Amount
				  ,Signed_Line_Percent
				  ,isnull(Deductible_Amount,0) as Deductible_Amount
				  ,Gross_Premium_Paid_This_Time as AWACPremiumGrossOriginalCurrency
				FROM EDW_PREPROD.dbo.VIPR_Bordereaux_Premium_Combined
				  where Declaration_Reference = @v_PLCY_NBR 
				  and Original_Currency_Code = @OriginalCurrencyCode
				  and isnull(Gross_Premium_Paid_This_Time,0) <> 0
			  
    ALLOCATEVIPROPENCURSOR:

		SET @v_save_AcctPremUSD = @AcctPremUSD
		SET @v_save_AcctPremOrig = @AcctPremOrig
		SET @v_save_Occurrence_Limit_USD = @Occurrence_Limit_USD
		SET @v_save_Occurrence_Part_Of_USD = @Occurrence_Part_Of_USD
		SET @v_save_Occurrence_Attachment_USD = @Occurrence_Attachment_USD
		SET @v_save_SIR_USD = @SIR_USD
		SET @v_save_Occurrence_Limit_Orig = @Occurrence_Limit_Orig
		SET @v_save_Occurrence_Part_Of_Orig = @Occurrence_Part_Of_Orig
		SET @v_save_Occurrence_Attachment_Orig = @Occurrence_Attachment_Orig
		SET @v_save_SIR_Orig = @SIR_Orig
		SET @v_save_layer1_ceiling = @v_layer1_ceiling
		SET @v_save_layer2_ceiling = @v_layer2_ceiling
		SET @v_save_layer3_ceiling = @v_layer3_ceiling
		SET @v_save_layer4_ceiling = @v_layer4_ceiling
		SET @v_vipr_alloc_switch = 'Y'

		SET @v_vipr_AcctPremUSD = 0
		SET @v_vipr_AcctPremOrig = 0
		SET @v_vipr_layer1_premium_usd = 0
		SET @v_vipr_layer2_premium_usd = 0
		SET @v_vipr_layer3_premium_usd = 0
		SET @v_vipr_layer4_premium_usd = 0
		SET @v_vipr_layer1_premium_orig = 0
		SET @v_vipr_layer2_premium_orig = 0
		SET @v_vipr_layer3_premium_orig = 0
		SET @v_vipr_layer4_premium_orig = 0

		OPEN reins_vipr_cursor

    ALLOCATEVIPRLOOP:

		FETCH NEXT FROM reins_vipr_cursor INTO @DeclarationRef, @InsuredName, @Risk_Code, @Section ,
		                                       @Sum_Insured_Amount, @Signed_Line_Percent, @Deductible_Amount,
		                                       @AWACPremiumGrossOriginalCurrency
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEVIPRFINISH

		set @AcctPremOrig = round(@AWACPremiumGrossOriginalCurrency*(@Signed_Line_Percent/100), 2)*@v_vipr_multiplier
		set @AcctPremUSD = round(@AWACPremiumGrossOriginalCurrency*(@Signed_Line_Percent/100)*@v_vipr_ExchangeRate, 2)*@v_vipr_multiplier

		SET @Occurrence_Limit_Orig = round(@Sum_Insured_Amount*(@Signed_Line_Percent/100),2)
		SET @Occurrence_Part_Of_Orig = round(@Sum_Insured_Amount,2)
		SET @Occurrence_Attachment_Orig = round(@Deductible_Amount,2)
		SET @SIR_Orig = 0
		SET @Occurrence_Limit_USD = round(@Sum_Insured_Amount*(@Signed_Line_Percent/100)*@v_vipr_ExchangeRate, 2)
		SET @Occurrence_Part_Of_USD =round(@Sum_Insured_Amount*@v_vipr_ExchangeRate, 2)
		SET @Occurrence_Attachment_USD = round(@Deductible_Amount*@v_vipr_ExchangeRate, 2)
		SET @SIR_USD = 0

		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		SET @v_layer2_premium_usd = 0
		SET @v_layer3_premium_usd = 0
		SET @v_layer4_premium_usd = 0
		SET @v_layer2_premium_orig = 0
		SET @v_layer3_premium_orig = 0
		SET @v_layer4_premium_orig = 0

		IF ISNULL(@Occurrence_Limit_USD,0) = 0
		BEGIN
			SET @v_log_message = 'Invalid Occurrence_Limit_USD vipr: ' + convert(varchar(40),ISNULL(@Occurrence_Limit_USD,0))
			GOTO ALLOCATEWRITELOG
		END
		
		IF ISNULL(@Occurrence_Part_Of_USD,0) = 0
		BEGIN
			SET @Occurrence_Part_Of_USD = @Occurrence_Limit_USD
		END

		IF @Occurrence_Limit_USD > @Occurrence_Part_Of_USD
		BEGIN
			SET @v_log_message = 'Occurrence_Limit_USD > Occurrence_Part_Of_USD vipr: ' + convert(varchar(40),@Occurrence_Limit_USD) + ' - ' + convert(varchar(40),@Occurrence_Part_Of_USD)
			GOTO ALLOCATEWRITELOG
		END
		
		SET @v_layer1_ceiling = ISNULL(@LAYER1_CEILING,0)
		SET @v_layer2_ceiling = ISNULL(@LAYER2_CEILING,0)
		SET @v_layer3_ceiling = ISNULL(@LAYER3_CEILING,0)
		SET @v_layer4_ceiling = ISNULL(@LAYER4_CEILING,0)
        
		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD
		BEGIN
			SET @v_layer1_ceiling = round(@v_layer1_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer2_ceiling = round(@v_layer2_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer3_ceiling = round(@v_layer3_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer4_ceiling = round(@v_layer4_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
		IF @Occurrence_Part_Of_USD <= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEINSERT
		END

		GOTO ALLOCATE_PL_HC_GET_ILF_TABLE_ID
        
    ALLOCATE_PL_HC_OB_RISK_CODES:

		SELECT Risk_Code,cast(isnull(sum(Gross_Premium_Paid_This_Time*(Signed_Line_Percent/100)),0) as money) as vipr_premium,1 as vipr_multiplier,cast(1 as float) as vipr_diff_pct
			into #ob_vipr_prem_by_risk_code
			FROM EDW_PREPROD.dbo.VIPR_Bordereaux_Premium_Combined
			where Declaration_Reference = @v_PLCY_NBR
			and Original_Currency_Code = @OriginalCurrencyCode
			group by Risk_Code

		delete from #ob_vipr_prem_by_risk_code
		where vipr_premium = 0

		update #ob_vipr_prem_by_risk_code
		set vipr_multiplier = -1
		where not ((@AcctPremOrig > 0 and vipr_premium > 0) or (@AcctPremOrig < 0 and vipr_premium < 0))

		update #ob_vipr_prem_by_risk_code
		set vipr_diff_pct = (@AcctPremOrig - (vipr_premium*vipr_multiplier)) / vipr_premium*vipr_multiplier

		set @Risk_Code_OB = null

		select @Risk_Code_OB = risk_code,@v_vipr_multiplier = vipr_multiplier from #ob_vipr_prem_by_risk_code
		where abs(vipr_diff_pct) = (select min(abs(vipr_diff_pct)) from #ob_vipr_prem_by_risk_code)
		and abs(vipr_diff_pct) <= .1
		
		drop table #ob_vipr_prem_by_risk_code

		if @Risk_Code_OB is null
		BEGIN
			GOTO ALLOCATE_PL_HC_VENTILATED_CHECK
		END

		DECLARE reins_vipr_cursor CURSOR
		FOR
			select Declaration_Reference
			      ,Insured_Full_Name_or_Company_Name
				  ,Risk_Code
				  ,Section
				  ,Sum_Insured_Amount
				  ,Signed_Line_Percent
				  ,isnull(Deductible_Amount,0) as Deductible_Amount
				  ,Gross_Premium_Paid_This_Time as AWACPremiumGrossOriginalCurrency
				FROM EDW_PREPROD.dbo.VIPR_Bordereaux_Premium_Combined
				  where Declaration_Reference = @v_PLCY_NBR 
				  and Original_Currency_Code = @OriginalCurrencyCode
				  and Risk_Code = @Risk_Code_OB
				  and isnull(Gross_Premium_Paid_This_Time,0) <> 0
			  
		GOTO ALLOCATEVIPROPENCURSOR

    ALLOCATEVIPRFINISH:

		IF @v_vipr_AcctPremUSD = @v_save_AcctPremUSD and
		   @v_vipr_AcctPremOrig = @v_save_AcctPremOrig
		BEGIN
			SET @v_vipr_alloc_switch = 'E'
			GOTO ALLOCATEINSERT
		END

		IF @v_vipr_AcctPremOrig = @v_save_AcctPremOrig
			BEGIN
				SET @v_vipr_alloc_switch = 'U'
			END
		ELSE
			BEGIN
				SET @v_vipr_alloc_switch = 'O'
			END
	
		SET @AcctPremUSD = @v_save_AcctPremUSD - @v_vipr_AcctPremUSD
		SET @AcctPremOrig = @v_save_AcctPremOrig - @v_vipr_AcctPremOrig

		SET @Occurrence_Limit_USD = @v_save_Occurrence_Limit_USD
		SET @Occurrence_Part_Of_USD = @v_save_Occurrence_Part_Of_USD 
		SET @Occurrence_Attachment_USD = @v_save_Occurrence_Attachment_USD
		SET @SIR_USD = @v_save_SIR_USD
		SET @Occurrence_Limit_Orig = @v_save_Occurrence_Limit_Orig
		SET @Occurrence_Part_Of_Orig = @v_save_Occurrence_Part_Of_Orig
		SET @Occurrence_Attachment_Orig = @v_save_Occurrence_Attachment_Orig
		SET @SIR_Orig = @v_save_SIR_Orig
		SET @v_layer1_ceiling = @v_save_layer1_ceiling
		SET @v_layer2_ceiling = @v_save_layer2_ceiling
		SET @v_layer3_ceiling = @v_save_layer3_ceiling
		SET @v_layer4_ceiling = @v_save_layer4_ceiling

		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		SET @v_layer2_premium_usd = 0
		SET @v_layer3_premium_usd = 0
		SET @v_layer4_premium_usd = 0
		SET @v_layer2_premium_orig = 0
		SET @v_layer3_premium_orig = 0
		SET @v_layer4_premium_orig = 0

		IF @AcctPremUSD = 0 or @AcctPremOrig = 0
		BEGIN
			GOTO ALLOCATEINSERT
		END

		IF @Occurrence_Part_Of_USD <= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEINSERT
		END

		IF @v_vipr_layer2_premium_usd = 0  and @v_vipr_layer3_premium_usd = 0  and @v_vipr_layer4_premium_usd = 0  and 
		   @v_vipr_layer2_premium_orig = 0 and @v_vipr_layer3_premium_orig = 0 and @v_vipr_layer4_premium_orig = 0
		BEGIN
			GOTO ALLOCATEINSERT
		END

		GOTO ALLOCATE_PL_HC_GET_ILF_TABLE_ID
        
	ALLOCATE_PL_HC_VENTILATED_CHECK:

		SET @v_ventilated_plcy_lkup = @v_PLCY_NBR
		SET @v_ventlast_Occurrence_Attachment_USD = @Occurrence_Attachment_USD
		SET @v_policy1_limit = 0

	ALLOCATE_PL_HC_VENTILATED_LOOP:

		SET @v_VentilatedPolicy = NULL
		SET @v_VentilatedPolicySectDet = NULL

		SELECT @v_VentilatedPolicy = VentilatedPolicy,
		@v_VentilatedPolicySectDet = SectionDetailCode
		FROM EDW_PREPROD.dbo.LOOKUP_VENTILATED_POLICIES
		WHERE PolicyNumber = @v_ventilated_plcy_lkup
		and PolicyNumber <> VentilatedPolicy

		IF @v_VentilatedPolicy is null and @v_VentilatedFlag = 'N'
			BEGIN
				IF @Occurrence_Part_Of_USD <= @v_layer1_ceiling
					GOTO ALLOCATEINSERT
				ELSE
					GOTO ALLOCATE_PL_HC_GET_ILF_TABLE_ID
			END

		IF @v_VentilatedPolicy is null
			BEGIN
				IF @v_policy1_limit + @Occurrence_Limit_USD <= @v_layer1_ceiling_vent
					GOTO ALLOCATEINSERT
				ELSE
					GOTO ALLOCATE_PL_HC_GET_ILF_TABLE_ID
			END

		SET @v_ventilated_plcy_lkup = NULL

		SELECT @v_ventilated_plcy_lkup = MAP_POLICY.PLCY_NBR,
		       @v_ventilated_Occurrence_Limit_USD = CONVERT(DECIMAL(30, 2),SECT_DET.OCC_LIMIT * SECT_DET.OCC_EXCH_RT),
		       @v_ventilated_Occurrence_Part_Of_USD = CONVERT(DECIMAL(30, 2),SECT_DET.OCC_PART_OF * SECT_DET.OCC_EXCH_RT),
		       @v_ventilated_Occurrence_Attachment_USD = CONVERT(DECIMAL(30, 2),SECT_DET.OCC_ATTACH * SECT_DET.OCC_EXCH_RT),
		       @v_ventilated_Agg_Limit_USD = CONVERT(DECIMAL(30, 2),SECT_DET.AGG_LIAB_LIMIT * SECT_DET.AGG_LIAB_EXCH_RT),
		       @v_ventilated_Agg_Part_Of_USD = CONVERT(DECIMAL(30, 2),SECT_DET.AGG_LIAB_PART_OF * SECT_DET.AGG_LIAB_EXCH_RT),
		       @v_ventilated_Agg_Attachment_USD = CONVERT(DECIMAL(30, 2),SECT_DET.AGG_LIAB_ATTACH * SECT_DET.AGG_LIAB_EXCH_RT),
		       @v_ventilated_PLCY_EXPOSURE_USD = CONVERT(DECIMAL(30, 2),ATT_PLCY.PLCY_EXPOSURE_USD),
		       @v_ventilated_PLCY_LIMIT_USD = CONVERT(DECIMAL(30, 2),ATT_PLCY.PLCY_LIMIT_USD),
		       @v_ventilated_PLCY_EXCESS_USD = CONVERT(DECIMAL(30, 2),ATT_PLCY.PLCY_EXCESS_USD)

		FROM         
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT_DET ON MAP_POLICY.PLCY_SECT_DET = SECT_DET.BE_ID AND SECT_DET.END_DATE = '12/31/9999'

		WHERE MAP_POLICY.PLCY_NBR = @v_VentilatedPolicy
		and MAP_POLICY.MSTR_PLCY_CD_2 = @v_VentilatedPolicySectDet
		and MAP_POLICY.MSTR_PLCY_CD_3 = 'Not classified at this level'

		if @v_ventilated_plcy_lkup is null
			BEGIN
					SELECT @v_ventilated_plcy_lkup = MAP_POLICY.PLCY_NBR,
					@v_ventilated_Occurrence_Limit_USD = CONVERT(DECIMAL(30, 2),SECT_DET.OCC_LIMIT * SECT_DET.OCC_EXCH_RT),
					@v_ventilated_Occurrence_Part_Of_USD = CONVERT(DECIMAL(30, 2),SECT_DET.OCC_PART_OF * SECT_DET.OCC_EXCH_RT),
					@v_ventilated_Occurrence_Attachment_USD = CONVERT(DECIMAL(30, 2),SECT_DET.OCC_ATTACH * SECT_DET.OCC_EXCH_RT),
					@v_ventilated_Agg_Limit_USD = CONVERT(DECIMAL(30, 2),SECT_DET.AGG_LIAB_LIMIT * SECT_DET.AGG_LIAB_EXCH_RT),
					@v_ventilated_Agg_Part_Of_USD = CONVERT(DECIMAL(30, 2),SECT_DET.AGG_LIAB_PART_OF * SECT_DET.AGG_LIAB_EXCH_RT),
					@v_ventilated_Agg_Attachment_USD = CONVERT(DECIMAL(30, 2),SECT_DET.AGG_LIAB_ATTACH * SECT_DET.AGG_LIAB_EXCH_RT),
					@v_ventilated_PLCY_EXPOSURE_USD = CONVERT(DECIMAL(30, 2),ATT_PLCY.PLCY_EXPOSURE_USD),
					@v_ventilated_PLCY_LIMIT_USD = CONVERT(DECIMAL(30, 2),ATT_PLCY.PLCY_LIMIT_USD),
					@v_ventilated_PLCY_EXCESS_USD = CONVERT(DECIMAL(30, 2),ATT_PLCY.PLCY_EXCESS_USD)

				FROM         
					EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
					EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' LEFT OUTER JOIN
					EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT_DET ON MAP_POLICY.PLCY_SECT_DET = SECT_DET.BE_ID AND SECT_DET.END_DATE = '12/31/9999'

				WHERE MAP_POLICY.PLCY_NBR = @v_VentilatedPolicy
				and MAP_POLICY.MSTR_PLCY_CD_2 <> 'Not classified at this level'
				and MAP_POLICY.MSTR_PLCY_CD_3 = 'Not classified at this level'
			END

		if @v_ventilated_plcy_lkup is null
		BEGIN
			SET @v_log_message = 'Unable to find ventilated policy info: ' + @v_VentilatedPolicy
			GOTO ALLOCATEWRITELOG
		END

		IF ISNULL(@v_ventilated_Occurrence_Limit_USD,0) = 0 and ISNULL(@v_ventilated_Agg_Limit_USD,0) <> 0
		BEGIN
			SET @v_ventilated_Occurrence_Limit_USD = @v_ventilated_Agg_Limit_USD
			SET @v_ventilated_Occurrence_Part_Of_USD = @v_ventilated_Agg_Part_Of_USD
			SET @v_ventilated_Occurrence_Attachment_USD = @v_ventilated_Agg_Attachment_USD
		END

		IF ISNULL(@v_ventilated_Occurrence_Limit_USD,0) = 0 and ISNULL(@v_ventilated_Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			SET @v_ventilated_Occurrence_Limit_USD = @v_ventilated_PLCY_EXPOSURE_USD
			SET @v_ventilated_Occurrence_Part_Of_USD = @v_ventilated_PLCY_LIMIT_USD
			SET @v_ventilated_Occurrence_Attachment_USD = @v_ventilated_PLCY_EXCESS_USD
		END

		IF ISNULL(@v_ventilated_Occurrence_Limit_USD,0) = 0
		BEGIN
			SET @v_log_message = 'Invalid Ventilated Occurrence_Limit_USD: ' + convert(varchar(40),@v_ventilated_Occurrence_Limit_USD)
			GOTO ALLOCATEWRITELOG
		END
		
		IF ISNULL(@v_ventilated_Occurrence_Part_Of_USD,0) = 0
		BEGIN
			SET @v_ventilated_Occurrence_Part_Of_USD = @v_ventilated_Occurrence_Limit_USD
		END

		IF @v_ventilated_Occurrence_Limit_USD > @v_ventilated_Occurrence_Part_Of_USD
		BEGIN
			SET @v_log_message = 'Occurrence_Limit_USD > Occurrence_Part_Of_USD for ventilated policy: ' + convert(varchar(40),@v_ventilated_Occurrence_Limit_USD) + ' - ' + convert(varchar(40),@v_ventilated_Occurrence_Part_Of_USD)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ventilated_Occurrence_Attachment_USD >=  @v_ventlast_Occurrence_Attachment_USD
		BEGIN
			SET @v_log_message = 'Invalid ventilated policy limits for: ' + @v_VentilatedPolicy + ' ' + convert(varchar(40),@v_ventilated_Occurrence_Attachment_USD) + ' ' + convert(varchar(40),@v_ventlast_Occurrence_Attachment_USD)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_policy1_limit = @v_policy1_limit + @v_ventilated_Occurrence_Limit_USD
		SET @v_ventlast_Occurrence_Attachment_USD = @v_ventilated_Occurrence_Attachment_USD
		SET @v_ventilated_plcy_lkup = @v_VentilatedPolicy
		SET @v_VentilatedFlag = 'Y'

		GOTO ALLOCATE_PL_HC_VENTILATED_LOOP

	ALLOCATE_PL_HC_GET_ILF_TABLE_ID:

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @TransactionBranchGroup)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + @TREATY_NAME
			GOTO ALLOCATEWRITELOG
		END

		SET @v_assrd_mkt_cap = NULL
		SET @v_ASSRD_ANN_REV = NULL
		SET @v_ASSURED_TOTAL_REVENUE = NULL
		SET @v_Sector = NULL
		SET @v_Revenue_US = NULL
		SET @v_Revenue_ROW = NULL
		SET @v_Revenue_Total = NULL
		SET @v_IndustryClass = NULL

		SELECT @v_assrd_mkt_cap = isnull(MPD.ASSRD_MKT_CAP,'0'),
		       @v_ASSRD_ANN_REV = isnull(MPD.ASSRD_ANN_REV,'0'),
		       @v_ASSURED_TOTAL_REVENUE = isnull(MPD.ASSURED_TOTAL_REVENUE,'0'),
			   @v_Sector = isnull(NAIC.Sector,'Uncoded'),
		       @v_Revenue_US = MPD.PolicySpecific_Revenue_US,
		       @v_Revenue_ROW = MPD.PolicySpecific_Revenue_ROW,
		       @v_Revenue_Total = MPD.PolicySpecific_Revenue_Total,
		       @v_IndustryClass = rtrim(isnull(MPD.IndustryClass,'MISCELLANEOUS'))
			FROM EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy
				INNER JOIN EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW mpd on att_plcy.BE_ID = mpd.BE_ID
				left outer join EDW_PREPROD.dbo.NAIC_2007 NAIC on MPD.ASSRD_NAIC = NAIC.NAIC_Code
			where att_plcy.PLCY_NBR = @v_PLCY_NBR
	
		if @v_IndustryClass = 'MISCELLANEOUS' and @POLICY_SOURCE = 'GENIUS'
			BEGIN
				SELECT @v_IndustryClass = rtrim(isnull(INDUSTRY_CLASS_DESC,'MISCELLANEOUS'))
				FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_INDUSTRY_CLASS
				where PolicyNumber = @v_PLCY_NBR and SectionDetailCode = @PolicySectionDetailCode
			END

		if @v_Revenue_US = 0
			BEGIN
				SET @v_policy_revenue = round(@v_Revenue_Total*@ExchangeRate,0)
			END
		ELSE
			BEGIN
				SET @v_policy_revenue = @v_Revenue_US
			END
		
		IF @v_policy_revenue = 0
			BEGIN
				SET @v_num_assrd_ANN_REV = case when @v_ASSRD_ANN_REV in ('Uncoded','-9999') then 0 else cast(@v_ASSRD_ANN_REV as NUMERIC(18,0)) end
				SET @v_num_assrd_TOTAL_REVENUE = case when @v_ASSURED_TOTAL_REVENUE in ('Uncoded','-9999') then 0 else cast(@v_ASSURED_TOTAL_REVENUE as NUMERIC(18,0)) end
				if @v_num_assrd_TOTAL_REVENUE = 0
					BEGIN
						SET @v_policy_revenue = round(@v_num_assrd_ANN_REV*@ExchangeRate,0)
					END
				ELSE
					BEGIN
						SET @v_policy_revenue = @v_num_assrd_TOTAL_REVENUE
					END
			END

		if @TransactionBranchGroup <> 'USA' and @v_prod_dept_code = 'C2E' and @v_Sector = 'Construction'
			BEGIN
				SET @v_policy_revenue = @v_policy_revenue * .1
			END

		if @v_IndustryClass = 'FINANCIAL INSTITUTION'
			BEGIN
				SET @v_IndustryClass = 'FINANCIAL INSTITUTIONS'
			END

		if @v_prod_dept_code <> 'C2F' and @v_IndustryClass not in ('ACCOUNTANTS','ACTUARIES','ARCHITECTS','CONSULTANTS','DESIGN & CONSTRUCT','ENGINEERS','FINANCIAL INSTITUTIONS','INSURANCE BROKERS','INFORMATION TECHNOLOGY','MEDIA, ENTERTAINMENT & PUBLISH','SOLICITORS','SURVEYORS')
			BEGIN
				SET @v_IndustryClass = 'MISCELLANEOUS'
			END

		SET @v_num_mkt_cap = case when @v_assrd_mkt_cap in ('Uncoded','-9999') then 0 else cast(@v_assrd_mkt_cap as NUMERIC(18,0)) end
		
		SET @v_exposure_name = NULL
		SET @v_exposure_value = NULL
		
		if @TransactionBranchGroup = 'Asia' and @TXN_BRCH_CD = 'LLYSING'
			BEGIN
				SET @v_table_id = case when @treaty_id < 200 then 103 else 126 end
				GOTO ALLOCATE_PL_HC_SET_RET
			END
		
		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C2' and @v_lob_code in ('C2C','C2L','C2M','C2N','C2O','C2X','C2Z','C4B','C4O','C4U','C4V','C4AL','C4EL','C4PI','C4B1','C6M','C6R')
		BEGIN
			SET @v_exposure_name = 'Revenues'
			SET @v_exposure_value = 200000000
		END

		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C2' and 
		   @v_lob_code in ('-9999','C1A','C1D','C2B','C2D','C2E','C2F','C4M','C2G','C2K','C2Q','C2S','C2V','C2W','C45','C4C','C4D','C4K','C4S','C4Z','C6D','C6P')
		BEGIN
			SET @v_exposure_name = 'med'
		END

		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C2' and 
		   @v_lob_code in ('C2A','C2R','C2T','C2U','C44','C47','C48','C49','C4A','C4E','C4F','C4G','C4H','C4I','C4L','C4N','C4P','C4Q','C4R','C4T','C4Y','C6S','C6K','C6I','C6Q','C4A1','C6O')
		BEGIN
			SET @v_exposure_name = 'Market Cap'
			SET @v_exposure_value = case when @v_num_mkt_cap = 0 then 300000000 else @v_num_mkt_cap end
		END

		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C2E' and 
		   @v_lob_code in ('-9999','C2C','C2L','C2M','C2N','C2O','C2Z','C4B','C4N','C4P','C4O','C4Q','C4R','C4AL','C4EL','C4PI','C6F','C6H','C6I','C6M','C6N')
		BEGIN
			SET @v_exposure_name = 'Revenues'
			SET @v_exposure_value = 200000000
		END

		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C2E' and @v_lob_code in ('C1D','C2F','C2Q','C2R','C2S','C2V','C2W','C4C','C4D','C4L')
		BEGIN
			SET @v_exposure_name = 'med'
		END

		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C2E' and @v_lob_code in ('C2A','C4A','C4G','C4Y')
		BEGIN
			SET @v_exposure_name = 'Market Cap'
			SET @v_exposure_value = case when @v_num_mkt_cap = 0 then 300000000 else @v_num_mkt_cap end
		END

		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C3' and @v_lob_code = 'C3I'
		BEGIN
			SET @v_exposure_name = 'Revenues'
			SET @v_exposure_value = 200000000
		END
		
		if @TransactionBranchGroup = 'Bermuda' and @v_prod_dept_code = 'C3' and @v_lob_code in ('C2I','C3D')
		BEGIN
			SET @v_exposure_name = 'Revenues'
			SET @v_exposure_value = case when @v_policy_revenue = 0 then 50000000 else @v_policy_revenue end
		END
		
		if @TransactionBranchGroup = 'Europe' and @v_prod_dept_code in ('C2','C2E') and @v_lob_code in ('C4AL','C4EL')
		BEGIN
			GOTO ALLOCATE_PL_HC_SET_RET
		END

		if @TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2' and @v_lob_code <> 'C4PI'
		BEGIN
			SET @v_exposure_name = 'med-low'
		END

		if (@TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2' and @v_lob_code = 'C4PI' and @v_IndustryClass = 'SOLICITORS') or
		   (@TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2E' and @v_IndustryClass = 'SOLICITORS')
		BEGIN
			SET @v_exposure_name = 'E'
		END

		if (@TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2' and @v_lob_code = 'C4PI' and @v_IndustryClass <> 'SOLICITORS') or
		   (@TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2E' and @v_IndustryClass <> 'SOLICITORS')
		BEGIN
			SET @v_exposure_name = CASE when @v_policy_revenue = 0 then 'A'
			                            when @v_policy_revenue <= 75000000 then 'A'
			                            when @v_policy_revenue <= 300000000 then 'B'
										else 'D' END
		END

		if @TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2F' and @v_lob_code in ('C44','C47','C48','C49','C4A1','C4D','C4E','C4G','C4H','C4I','C4T','C6S','-9999')
		BEGIN
			SET @v_exposure_name = 'med-low'
		END

		if @TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2F' and @v_lob_code in ('C2Z','C4B','C4B1','C4Q','C2F','C4C','C4M','C6F','C4R','C6I','C4N') and
		   @v_IndustryClass not in ('INVESTMENT BANK','INVESTMENT MANAGER','HEDGE FUND MANAGER','PROPERTY FUND MANAGER','FUND','PRIVATE EQUITY / VC','EXCHANGE/CLEARING','STOCKBROKER/WEALTH MANAGER','CORPORATE FINANCE')
		BEGIN
			SET @v_exposure_name = 'medium'
		END

		if @TransactionBranchGroup = 'Europe' and @v_prod_dept_code = 'C2F' and @v_lob_code in ('C2Z','C4B','C4B1','C4Q','C2F','C4C','C4M','C6F','C4R','C6I','C4N') and
		   @v_IndustryClass in ('INVESTMENT BANK','INVESTMENT MANAGER','HEDGE FUND MANAGER','PROPERTY FUND MANAGER','FUND','PRIVATE EQUITY / VC','EXCHANGE/CLEARING','STOCKBROKER/WEALTH MANAGER','CORPORATE FINANCE')
		BEGIN
			SET @v_exposure_name = CASE when @v_policy_revenue = 0 then 'medium'
			                            when @v_policy_revenue < 500000000 then 'small'
			                            when @v_policy_revenue <= 1000000000 then 'medium'
										else 'large' END
		END

		if @TransactionBranchGroup = 'Asia' and @v_prod_dept_code = 'C2' and @treaty_id < 200 and
		   @v_lob_code in ('-9999','C4@','ADO','API','ADP','C41','C42','C43','C44','C46','C47','C48','C49','C4A','C4AB','C4C','C4D','C4DA','C4E','C4G','C4H','C4IM','C4J','C4K','C4L','C4LB','C4M','C4R','C4S','C4T','C4U','C4V','C4W','C4X','C4Y','C6A','C6B','C6C','C6D')
		BEGIN
			SET @v_exposure_name = case when @TXN_BRCH_CD = 'AUS' then 'med' else 'low' end
		END

		if @TransactionBranchGroup = 'Asia' and @v_prod_dept_code = 'C2' and @treaty_id >= 200 and @v_lob_code in ('C4E','C6B','C6C')
		BEGIN
			SET @v_exposure_name = case when @TXN_BRCH_CD = 'AUS' then 'med-high' else 'med-low' end
		END

		if @TransactionBranchGroup = 'Asia' and @v_prod_dept_code = 'C2' and @treaty_id >= 200 and 
		   @v_lob_code in ('-9999','C41','C42','C43','C44','C46','C47','C48','C49','C4A','C4C','C4D','C4G','C4H','C4J','C4K','C4L','C4M','C4R','C4S','C4T','C4U','C4V','C4W','C4X','C4Y','C6A','C6D','C4AB','C4DA','C4IM','C4LB','C4@','ADO','API','ADP')
		BEGIN
			SET @v_exposure_name = case when @TXN_BRCH_CD = 'AUS' then 'med-high' else 'low' end
		END

		if @TransactionBranchGroup = 'Asia' and @v_prod_dept_code = 'C2' and @v_lob_code in ('C4B','C4B1','C4N','C4P','C4Q','C6F','C6N','C6R') and @v_IndustryClass = 'SOLICITORS'
		BEGIN
			SET @v_exposure_name = 'E'
		END

		if @TransactionBranchGroup = 'Asia' and @v_prod_dept_code = 'C2' and @v_lob_code in ('C4B','C4B1','C4N','C4P','C4Q','C6F','C6N','C6R') and @v_IndustryClass <> 'SOLICITORS'
		BEGIN
			SET @v_exposure_name = CASE when @v_policy_revenue = 0 then 'A'
			                            when @v_policy_revenue <= 75000000 then 'A'
			                            when @v_policy_revenue <= 300000000 then 'B'
										else 'D' END
		END

		if @TransactionBranchGroup = 'Asia' and @v_prod_dept_code = 'C2E' and @v_IndustryClass = 'SOLICITORS'
		BEGIN
			SET @v_exposure_name = 'E'
		END

		if @TransactionBranchGroup = 'Asia' and @v_prod_dept_code = 'C2E' and @v_IndustryClass <> 'SOLICITORS'
		BEGIN
			SET @v_exposure_name = CASE when @v_policy_revenue = 0 then 'A'
			                            when @v_policy_revenue <= 75000000 then 'A'
			                            when @v_policy_revenue <= 300000000 then 'B'
										else 'D' END
		END

    ALLOCATE_PL_HC_SET_RET:

		if @v_prod_dept_code = 'C3'
			BEGIN
				SET @v_policy_retention = @SIR_USD
			END
		ELSE
			BEGIN
				if @POLICY_SOURCE = 'OPENBOX' 
					BEGIN
						 SET @v_policy_retention = @PLCY_DEDUCTIBLE_USD
					END
				ELSE
					BEGIN
						if @AGG_LIAB_RETENTION is null or @AGG_LIAB_RETENTION in ('0','9999','-9999')
							BEGIN
								 SET @v_policy_retention = 0 
							END
						ELSE
							BEGIN
								SET @v_policy_retention = round(cast(@AGG_LIAB_RETENTION as NUMERIC(18,0))*@AGG_LIAB_EXCH_RT,0)
							END
					END
			END
		
		if @v_VentilatedFlag = 'Y'
		BEGIN
			GOTO ALLOCATEVENILATED
		END

		SET @v_ceiling1_plus_att_ret_limit = @v_layer1_ceiling + @Occurrence_Attachment_USD + @v_policy_retention

		if @v_layer2_ceiling = 0 or @v_layer2_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = @v_layer2_ceiling + @Occurrence_Attachment_USD + @v_policy_retention
			END
		
		if @v_layer3_ceiling = 0 or @v_layer3_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = @v_layer3_ceiling + @Occurrence_Attachment_USD + @v_policy_retention
			END
		
		SET @v_limit_plus_att_ret_limit = @Occurrence_Part_Of_USD + @Occurrence_Attachment_USD + @v_policy_retention
		SET @v_att_ret_limit = @Occurrence_Attachment_USD + @v_policy_retention

		SET @v_ceiling1_plus_att_ret_ilf = NULL
		SET @v_ceiling2_plus_att_ret_ilf = NULL
		SET @v_ceiling3_plus_att_ret_ilf = NULL
		SET @v_limit_plus_att_ret_ilf = NULL
		SET @v_att_ret_ilf = NULL
		
		SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_ceiling1_plus_att_ret_limit)
		
		if @v_ceiling1_plus_att_ret_ilf is not null
			BEGIN
				SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_ceiling2_plus_att_ret_limit)
				SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_ceiling3_plus_att_ret_limit)
				SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_limit_plus_att_ret_limit)
				SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_att_ret_limit)
			END
		ELSE
			BEGIN
				SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_ceiling1_plus_att_ret_limit)
				SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_ceiling2_plus_att_ret_limit)
				SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_ceiling3_plus_att_ret_limit)
				SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_limit_plus_att_ret_limit)
				SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_att_ret_limit)
			END
		
		if @v_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-15 limit: ' + convert(varchar(40),@v_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_limit_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-16 limit: ' + convert(varchar(40),@v_limit_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling1_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-17 limit: ' + convert(varchar(40),@v_ceiling1_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling2_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-18 limit: ' + convert(varchar(40),@v_ceiling2_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling3_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-19 limit: ' + convert(varchar(40),@v_ceiling3_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

    ALLOCATEUSINGILFS:

		SET @v_ilf_pct_numerator = @v_ceiling1_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)
		
		SET @v_layer1_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer1_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		IF @Occurrence_Part_Of_USD <= @v_layer2_ceiling
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD - @v_layer1_premium_usd
			SET @v_layer2_premium_orig = @AcctPremOrig - @v_layer1_premium_orig
			GOTO ALLOCATEINSERT
		END

		SET @v_ilf_pct_numerator = @v_ceiling2_plus_att_ret_ilf - @v_ceiling1_plus_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)
		
		SET @v_layer2_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer2_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		IF @Occurrence_Part_Of_USD <= @v_layer3_ceiling
		BEGIN
			SET @v_layer3_premium_usd = @AcctPremUSD - @v_layer1_premium_usd - @v_layer2_premium_usd
			SET @v_layer3_premium_orig = @AcctPremOrig - @v_layer1_premium_orig - @v_layer2_premium_orig
			GOTO ALLOCATEINSERT
		END

		SET @v_ilf_pct_numerator = @v_ceiling3_plus_att_ret_ilf - @v_ceiling2_plus_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)
		
		SET @v_layer3_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer3_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer4_premium_usd = @AcctPremUSD - @v_layer1_premium_usd - @v_layer2_premium_usd - @v_layer3_premium_usd
		SET @v_layer4_premium_orig = @AcctPremOrig - @v_layer1_premium_orig - @v_layer2_premium_orig - @v_layer3_premium_orig

		GOTO ALLOCATEINSERT

    ALLOCATEVENILATED:

		SET @v_layer1_premium_usd = 0
		SET @v_layer1_premium_orig = 0

		SET @v_att_ret_ilf = NULL
		SET @v_limit_plus_att_ret_ilf = NULL
		
		SET @v_att_ret_limit = @Occurrence_Attachment_USD + @v_policy_retention

		SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_att_ret_limit)
		
		if @v_att_ret_ilf is null
			BEGIN
				SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_att_ret_limit)
			END
		
		if @v_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-20 limit: ' + convert(varchar(40),@v_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_limit_plus_att_ret_limit = @Occurrence_Part_Of_USD + @Occurrence_Attachment_USD + @v_policy_retention

		SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_limit_plus_att_ret_limit)

		if @v_limit_plus_att_ret_ilf is null
			BEGIN
				SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_limit_plus_att_ret_limit)
			END
		
		if @v_limit_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-21 limit: ' + convert(varchar(40),@v_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD
		BEGIN
			SET @v_policy1_limit = round(@v_policy1_limit / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
        If @Occurrence_Part_Of_USD <= @v_layer2_ceiling
			BEGIN
				GOTO ALLOCATEVENILATED2LAYERS
			END

        If @Occurrence_Part_Of_USD <= @v_layer3_ceiling
			BEGIN
				GOTO ALLOCATEVENILATED3LAYERS
			END

		GOTO ALLOCATEVENILATED4LAYERS

    ALLOCATEVENILATED2LAYERS:

        If @v_policy1_limit >= @v_layer1_ceiling
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD
			SET @v_layer2_premium_orig = @AcctPremOrig
            GOTO ALLOCATEINSERT
		END
        
		SET @v_stacked_limit = @v_layer1_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf1 = NULL
		
		SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf1 is null
			BEGIN
				SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf1 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-1 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ilf_pct_numerator = @v_stacked_ilf1 - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer1_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer1_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer2_premium_usd = @AcctPremUSD - @v_layer1_premium_usd
		SET @v_layer2_premium_orig = @AcctPremOrig - @v_layer1_premium_orig

        GOTO ALLOCATEINSERT

    ALLOCATEVENILATED3LAYERS:

        If @v_policy1_limit >= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEVENILATED3LAYERS2
	    END

		SET @v_stacked_limit = @v_layer1_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf1 = NULL
		
		SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf1 is null
			BEGIN
				SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf1 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-2 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

        SET @v_stacked_limit = @v_layer2_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf2 = NULL
		
		SET @v_stacked_ilf2 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf2 is null
			BEGIN
				SET @v_stacked_ilf2 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf2 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-3 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ilf_pct_numerator = @v_stacked_ilf1 - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer1_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer1_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_ilf_pct_numerator = @v_stacked_ilf2 - @v_stacked_ilf1
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer2_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer2_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer3_premium_usd = @AcctPremUSD - @v_layer1_premium_usd - @v_layer2_premium_usd
		SET @v_layer3_premium_orig = @AcctPremOrig - @v_layer1_premium_orig - @v_layer2_premium_orig

        GOTO ALLOCATEINSERT

    ALLOCATEVENILATED3LAYERS2:

        If @v_policy1_limit >= @v_layer2_ceiling
		BEGIN
			SET @v_layer3_premium_usd = @AcctPremUSD
			SET @v_layer3_premium_orig = @AcctPremOrig
            GOTO ALLOCATEINSERT
		END
        
		SET @v_stacked_limit = @v_layer2_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf1 = NULL
		
		SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf1 is null
			BEGIN
				SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf1 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-4 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ilf_pct_numerator = @v_stacked_ilf1 - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer2_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer2_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer3_premium_usd = @AcctPremUSD - @v_layer2_premium_usd
		SET @v_layer3_premium_orig = @AcctPremOrig - @v_layer2_premium_orig

        GOTO ALLOCATEINSERT

    ALLOCATEVENILATED4LAYERS:

        If @v_policy1_limit >= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEVENILATED4LAYERS2
	    END

		SET @v_stacked_limit = @v_layer1_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf1 = NULL
		
		SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf1 is null
			BEGIN
				SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf1 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-5 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

        SET @v_stacked_limit = @v_layer2_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf2 = NULL
		
		SET @v_stacked_ilf2 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf2 is null
			BEGIN
				SET @v_stacked_ilf2 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf2 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-6 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

        SET @v_stacked_limit = @v_layer3_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf3 = NULL
		
		SET @v_stacked_ilf3 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf3 is null
			BEGIN
				SET @v_stacked_ilf3 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf3 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-7 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ilf_pct_numerator = @v_stacked_ilf1 - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer1_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer1_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_ilf_pct_numerator = @v_stacked_ilf2 - @v_stacked_ilf1
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer2_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer2_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_ilf_pct_numerator = @v_stacked_ilf3 - @v_stacked_ilf2
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer3_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer3_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer4_premium_usd = @AcctPremUSD - @v_layer1_premium_usd - @v_layer2_premium_usd - @v_layer3_premium_usd
		SET @v_layer4_premium_orig = @AcctPremOrig - @v_layer1_premium_orig - @v_layer2_premium_orig - @v_layer3_premium_orig

        GOTO ALLOCATEINSERT

    ALLOCATEVENILATED4LAYERS2:

        If @v_policy1_limit >= @v_layer2_ceiling
		BEGIN
			GOTO ALLOCATEVENILATED4LAYERS3
	    END

		SET @v_stacked_limit = @v_layer2_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf1 = NULL
		
		SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf1 is null
			BEGIN
				SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf1 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-8 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

        SET @v_stacked_limit = @v_layer3_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf2 = NULL
		
		SET @v_stacked_ilf2 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf2 is null
			BEGIN
				SET @v_stacked_ilf2 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf2 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-9 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ilf_pct_numerator = @v_stacked_ilf1 - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer2_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer2_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_ilf_pct_numerator = @v_stacked_ilf2 - @v_stacked_ilf1
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer3_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer3_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer4_premium_usd = @AcctPremUSD - @v_layer2_premium_usd - @v_layer3_premium_usd
		SET @v_layer4_premium_orig = @AcctPremOrig - @v_layer2_premium_orig - @v_layer3_premium_orig

        GOTO ALLOCATEINSERT

    ALLOCATEVENILATED4LAYERS3:

        If @v_policy1_limit >= @v_layer3_ceiling
		BEGIN
			SET @v_layer4_premium_usd = @AcctPremUSD
			SET @v_layer4_premium_orig = @AcctPremOrig
            GOTO ALLOCATEINSERT
		END
        
		SET @v_stacked_limit = @v_layer3_ceiling - @v_policy1_limit + @v_att_ret_limit

		SET @v_stacked_ilf1 = NULL
		
		SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
		
		if @v_stacked_ilf1 is null
			BEGIN
				SET @v_stacked_ilf1 = EDW_PREPROD.dbo.get_ilf_table_lookup(@v_table_id,@TREATY_TYPE,@v_exposure_name,@v_exposure_value,@v_stacked_limit)
			END
		
		if @v_stacked_ilf1 is null
		BEGIN
			SET @v_log_message = 'Unable to find stacked ilf-10 limit: ' + convert(varchar(40),@v_stacked_limit)
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ilf_pct_numerator = @v_stacked_ilf1 - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)

		SET @v_layer3_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer3_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer4_premium_usd = @AcctPremUSD - @v_layer3_premium_usd
		SET @v_layer4_premium_orig = @AcctPremOrig - @v_layer3_premium_orig

    ALLOCATEINSERT:

		IF @v_vipr_alloc_switch in ('Y','O','U')
		BEGIN
			SET @v_vipr_AcctPremUSD = @v_vipr_AcctPremUSD + @AcctPremUSD
			SET @v_vipr_AcctPremOrig = @v_vipr_AcctPremOrig + @AcctPremOrig
			SET @v_vipr_layer1_premium_usd = @v_vipr_layer1_premium_usd + @v_layer1_premium_usd
			SET @v_vipr_layer2_premium_usd = @v_vipr_layer2_premium_usd + @v_layer2_premium_usd
			SET @v_vipr_layer3_premium_usd = @v_vipr_layer3_premium_usd + @v_layer3_premium_usd
			SET @v_vipr_layer4_premium_usd = @v_vipr_layer4_premium_usd + @v_layer4_premium_usd
			SET @v_vipr_layer1_premium_orig = @v_vipr_layer1_premium_orig + @v_layer1_premium_orig
			SET @v_vipr_layer2_premium_orig = @v_vipr_layer2_premium_orig + @v_layer2_premium_orig
			SET @v_vipr_layer3_premium_orig = @v_vipr_layer3_premium_orig + @v_layer3_premium_orig
			SET @v_vipr_layer4_premium_orig = @v_vipr_layer4_premium_orig + @v_layer4_premium_orig
		END

		IF @v_vipr_alloc_switch = 'Y'
		BEGIN
			GOTO ALLOCATEVIPRLOOP
		END

		IF @v_vipr_alloc_switch in ('E','O','U')
		BEGIN
			SET @AcctPremUSD = @v_vipr_AcctPremUSD 
			SET @AcctPremOrig = @v_vipr_AcctPremOrig
			SET @v_layer1_premium_usd = @v_vipr_layer1_premium_usd
			SET @v_layer2_premium_usd = @v_vipr_layer2_premium_usd
			SET @v_layer3_premium_usd = @v_vipr_layer3_premium_usd
			SET @v_layer4_premium_usd = @v_vipr_layer4_premium_usd
			SET @v_layer1_premium_orig = @v_vipr_layer1_premium_orig
			SET @v_layer2_premium_orig = @v_vipr_layer2_premium_orig
			SET @v_layer3_premium_orig = @v_vipr_layer3_premium_orig
			SET @v_layer4_premium_orig = @v_vipr_layer4_premium_orig
		END

		if @TREATY_TYPE = 'PL XOL' and @TREATY_ID >= 200
		BEGIN
			SET @v_layer3_premium_usd = @v_layer3_premium_usd + @v_layer2_premium_usd
			SET @v_layer3_premium_orig = @v_layer3_premium_orig + @v_layer2_premium_orig
			SET @v_layer2_premium_usd = 0
			SET @v_layer2_premium_orig = 0
		END

		SET @v_comb_trx_premium_usd = @v_comb_trx_premium_usd + @AcctPremUSD
		SET @v_comb_layer1_premium_usd = @v_comb_layer1_premium_usd + @v_layer1_premium_usd
		SET @v_comb_layer2_premium_usd = @v_comb_layer2_premium_usd + @v_layer2_premium_usd
		SET @v_comb_layer3_premium_usd = @v_comb_layer3_premium_usd + @v_layer3_premium_usd
		SET @v_comb_layer4_premium_usd = @v_comb_layer4_premium_usd + @v_layer4_premium_usd

		SET @v_comb_trx_premium_orig = @v_comb_trx_premium_orig + @AcctPremOrig
		SET @v_comb_layer1_premium_orig = @v_comb_layer1_premium_orig + @v_layer1_premium_orig
		SET @v_comb_layer2_premium_orig = @v_comb_layer2_premium_orig + @v_layer2_premium_orig
		SET @v_comb_layer3_premium_orig = @v_comb_layer3_premium_orig + @v_layer3_premium_orig
		SET @v_comb_layer4_premium_orig = @v_comb_layer4_premium_orig + @v_layer4_premium_orig

    ALLOCATEFLAGTRX:

		GOTO ALLOCATELOOP

    ALLOCATEWRITELOG:

		set @v_wrote_log_data = 'Y'
		
		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG
			(time_stamp,procedure_name,transaction_id,error_message)
			VALUES (getdate(),@v_process_name,@v_trx_being_processed,@v_log_message) 
		
		GOTO ALLOCATELOOP

    ALLOCATEFINISH:

		CLOSE reins_trx_cursor
		DEALLOCATE reins_trx_cursor
           
		if @v_wrote_log_data = 'N'
			BEGIN
				SET @v_user_message = 'All allocations balance thru period: ' + @v_accounting_period
			END
		ELSE
			BEGIN
				SET @v_user_message = 'There are allocations that dont balance thru period: ' + @v_accounting_period
			END

		truncate table edw_preprod.dbo.LOOKUP_TREATY_REALLOCATIONS

		insert into edw_preprod.dbo.LOOKUP_TREATY_REALLOCATIONS
		select SUBSTRING(error_message,41,3) as treaty_id,SUBSTRING(error_message,55,charindex(' Load trx prem usd',error_message)-55) as plcy_nbr 
		from EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG
		where error_message like '% Load trx prem usd%'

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
						
        --COMMIT TRANSACTION 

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

