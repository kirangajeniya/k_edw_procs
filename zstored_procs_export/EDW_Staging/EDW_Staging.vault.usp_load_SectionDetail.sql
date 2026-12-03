-- Database: EDW_Staging
-- Schema: vault
-- Procedure: usp_load_SectionDetail


--EXEC [Websure].[usp_load_SectionDetail]
--SELECT * FROM edw_staging.Websure.SectionDetail WHERE Occurrence_Limit IS NOT NULL
CREATE  PROCEDURE [vault].[usp_load_SectionDetail]
AS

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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


    BEGIN TRY 

        BEGIN TRANSACTION; 

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'Vault';

        /*delete table before load*/
		Truncate TABLE  EDW_Staging.Vault.SectionDetail
      --  WHERE   source_key = @source_key;

        INSERT INTO [EDW_Staging].[Vault].[SectionDetail]
                   ([PolicyCode]
                   ,[SectionCode]
                   ,[SectionDetailCode]
                   ,[SectionDetailName]
                   ,[SectionDetailEndorsementNumber]
                   ,[SectionDetailEndorsementStartDate]
                   ,[SectionDetailEndorsementEndDate]
                   ,[ProductCode]
                   ,[LOBCode]
                   ,[PUCCode]
                   ,[PLCY_SD_CAPT]
                   ,[PLCY_SD_RECUR_FLG]
                   ,[PLCY_SD_FLG_5]
                   ,[PLCY_SD_FLG_6]
                   ,[PLCY_SD_CONST_CD]
                   ,[PLCY_SD_RSK_LOC_CD]
                   ,[PLCY_SD_AREA_2_CD]
                   ,[PLCY_SD_AREA_3_CD]
                   ,[PLCY_SD_GEO_CLASS_CD]
                   ,[ProductGroup_SectionCode]
                   ,[Kalido_TransactionDateTime]
                   ,[CNTNT_VAL]
                   ,[CNTNT_VAL_USD]
                   ,[BI_VAL]
                   ,[BI_VAL_USD]
                   ,[CAEQ_VAL]
                   ,[CAEQ_VAL_USD]
                   ,[FL_TX_WIND_VAL]
                   ,[FL_TX_WIND_VAL_USD]
                   ,[CA_EQ_FLG]
                   ,[EQ_FLG]
                   ,[FLOOD_FLG]
                   ,[DIC_FLG]
                   ,[MB_FLG]
                   ,[NET_ONLY_FLG]
                   ,[AWAC_PART_LYR]
                   ,[FF_COMP_NM]
                   ,[FF_PLCY_NBR]
                   ,[FF_EFF_DT]
                   ,[FF_EXP_DT]
                   ,[FF_PER_CLM_AMT]
                   ,[FF_ANN_AGG]
                   ,[FF_PREM]
                   ,[FF_PLCY_FORM]
                   ,[DAYS_TIL_PREM_DUE]
                   ,[EXT_RPTNG_PRD]
                   ,[OriginalCurrency]
                   ,[Aggregate_Liability_Limit]
                   ,[Aggregate_Liability_PartOf]
                   ,[Aggregate_Liability_Attach]
                   ,[Aggregate_Liability_Defense_InOut]
                   ,[Earthquake]
                   ,[AGG_Limits_per_Location_Project]
                   ,[AGG_Retention]
                   ,[Aggregate_Liability_Descript_01]
                   ,[Aggregare_Liability_Descript_02]
                   ,[Aggregate_Liability_ExchangeRate]
                   ,[AWAC_layer_ALAE]
                   ,[UL_layer_ALAE]
                   ,[SIR_layer_ALAE]
                   ,[AOP_Sublimit]
                   ,[AOP_Aggregate_Limit]
                   ,[AOP_Deductible]
                   ,[AOP_Deduct_Type]
                   ,[AOP__ExchangeRate]
                   ,[AOP_PD]
                   ,[AOP_Zone]
                   ,[AOP_BI]
                   ,[AOP_PER_ded]
                   ,[AOP_Min_Deductible]
                   ,[AOP_Max_Deductible]
                   ,[Acct_Values_Orig]
                   ,[Rate_Change]
                   ,[BII_Limit]
                   ,[BII_ExchangeRate]
                   ,[BII_Min]
                   ,[BII_Max]
                   ,[Buildings_Limit]
                   ,[Buildings_Min]
                   ,[Buildings_Max]
                   ,[Buildings_ExchangeRate]
                   ,[CA_EQ_Acct_Values_Orig]
                   ,[Reason_I_exposed_AWAC_capital]
                   ,[Contents_Limit]
                   ,[Contents_Min]
                   ,[Contents_Max]
                   ,[Contents_ExchangeRate]
                   ,[Loss_Record_5_year]
                   ,[Pollution_Code]
                   ,[Type_of_Count]
                   ,[Eff_Rate_Chg]
                   ,[Industry_Class]
                   ,[Alt_Exp_US]
                   ,[Alt_Exp_ROW]
                   ,[Layer_Number]
                   ,[Alt_Exposure_base_units]
                   ,[Flood_Occ_Limit]
                   ,[Flood_Agg_Limit]
                   ,[Flood_Deductible]
                   ,[Flood_ExchangeRate]
                   ,[Flood_PD]
                   ,[Flood_Zone]
                   ,[Flood_BI]
                   ,[Flood_PER_ded]
                   ,[Flood_Min_Deductible]
                   ,[Flooe_Max_Deductible]
                   ,[FL_TX_Acct_Values_Orig]
                   ,[AAL]
                   ,[FL_TX_ExchangeRate]
                   ,[Informational]
                   ,[Reinstatement_Type]
                   ,[Reinstatement_Number]
                   ,[Informational_ExchangeRate]
                   ,[Machinery_Breakdown_Sublimit]
                   ,[Machinery_Breakdown_Aggregate_Limit]
                   ,[Machinery_Breakdown_Deductible]
                   ,[Machinery_Breakdown_Deduct_Type]
                   ,[Machinery_Breakdown_PD]
                   ,[Machinery_Breakdown_Zone]
                   ,[Machinery_Breakdown_BI]
                   ,[Machinery_Breakdown_PER_ded]
                   ,[Machinery_Breakdown_Min_Deductible]
                   ,[Machinery_Breakdown_Max_Deductible]
                   ,[Machinery_Breakdown_ExchangeRate]
                   ,[Occurrence_Limit]
                   ,[Occurrence_PartOf]
                   ,[Occurrence_Attachment]
                   ,[Occurrence_ExchangeRate]
                   ,[Occurrence_Defense_InOut]
                   ,[OCC_Limits_per_Location_Project]
                   ,[Flood]
                   ,[DIC]
                   ,[Premium_100_PER]
                   ,[MB]
                   ,[OCC_Retention]
                   ,[AWAC_PER]
                   ,[EO_PER]
                   ,[Non_pay_Cancel]
                   ,[DO_PER]
                   ,[Other_PER]
                   ,[Occurrence_Layer_Number]
                   ,[Occurrence_Descript_01]
                   ,[Blended_Other_Description]
                   ,[Coverage]
                   ,[Occurrence_Descript_02]
                   ,[Other_Coverage]
                   ,[Deductible_Limit]
                   ,[Deductible_Min]
                   ,[Deductible_Max]
                   ,[Deductible_ExchangeRate]
                   ,[Property_Damage_Acct_Values_Orig]
                   ,[Average_Rates]
                   ,[Property_Damage_ExchangeRate]
                   ,[Prem_Adjustment_Frequency]
                   ,[Quake_Occ_Limit]
                   ,[Quake_Agg_Limit]
                   ,[Quake_Deductible]
                   ,[Quake_ExchangeRate]
                   ,[Quake_PD]
                   ,[Quake_Zone]
                   ,[Quake_BI]
                   ,[Quake_PER_ded]
                   ,[Quake_Min_Deductible]
                   ,[Quake_Max_Deductible]
                   ,[Per_Occurrence_Retention]
                   ,[Aggregate_Retention]
                   ,[Retention_ExchangeRate]
                   ,[Retention_Defense_InOut]
                   ,[RET_Limits_per_Location_Project]
                   ,[Reinsurance_Limit]
                   ,[Reinsurance_Deductible]
                   ,[Reinsurance_ExchangeRate]
                   ,[SelfInsuredRetention_Limit]
                   ,[SIR_Trigger]
                   ,[SIR_ExchangeRate]
                   ,[SIR_Descript_01]
                   ,[SIR_Descript_02]
                   ,[Aggregate_Sublimit_Amount]
                   ,[Aggregate_Sublimit_ExchangeRate]
                   ,[Aggregate_Sublimit_Part_of]
                   ,[Aggregate_Sublimit_Attachment]
                   ,[Aggregate_Sublimit_Defense_InOut]
                   ,[AGG_SUB_Limits_per_Location_Project]
                   ,[Non_Terrorism_Premium_100]
                   ,[AWAC_non_Terrorism_Premium]
                   ,[Terr_Prem_100]
                   ,[Terr_ExchangeRate]
                   ,[AWAC_Terr_Prem]
                   ,[TIV]
                   ,[TIV_ExchangeRate]
                   ,[Account_Description]
                   ,[Total_AWAC_G_Lim]
                   ,[Total_100_prem]
                   ,[Gross_Limit_USD]
                   ,[Total_100_Prem_USD]
                   ,[Total_AWAC_Prem_Orig]
                   ,[Total_AWAC_Prem_USD]
                   ,[Total_No_of_layers]
                   ,[AWAC_Per_Total]
                   ,[Wind_Occ_Limit]
                   ,[Wind_Agg_Limit]
                   ,[Wind_Deductible]
                   ,[Wind_PD]
                   ,[Wind_Zone]
                   ,[Wind_BI]
                   ,[Wind_Per_ded]
                   ,[Wind_Min_Deductible]
                   ,[Wind_Max_Deductible]
                   ,[Wind_ExchangeRate]
                   ,[ExtraExpense]
                   ,[ExtraExpense_ExchangeRate]
                   ,[NYFTZ]
                   ,[source_key])
       SELECT SEC.PolicyCode,
              SEC.SectionCode,
              SEC.SectionDetailCode,
              SEC.SectionDetailName,
              SEC.SectionDetailEndorsementNumber,
              SEC.SectionDetailEndorsementStartDate,
              SEC.SectionDetailEndorsementEndDate,
              SEC.ProductCode,
              SEC.LOBCode,
              SEC.PUCCode,
              SEC.PLCY_SD_CAPT,
              SEC.PLCY_SD_RECUR_FLG,
              SEC.PLCY_SD_FLG_5,
              SEC.PLCY_SD_FLG_6,
              SEC.PLCY_SD_CONST_CD,
              SEC.PLCY_SD_RSK_LOC_CD,
              SEC.PLCY_SD_AREA_2_CD,
              SEC.PLCY_SD_AREA_3_CD,
              SEC.PLCY_SD_GEO_CLASS_CD,
              SEC.ProductGroup_SectionCode,
              SEC.Kalido_TransactionDateTime,
              SEC.CNTNT_VAL,
              SEC.CNTNT_VAL_USD,
              SEC.BI_VAL,
              SEC.BI_VAL_USD,
              SEC.CAEQ_VAL,
              SEC.CAEQ_VAL_USD,
              SEC.FL_TX_WIND_VAL,
              SEC.FL_TX_WIND_VAL_USD,
              SEC.CA_EQ_FLG,
              SEC.EQ_FLG,
              SEC.FLOOD_FLG,
              SEC.DIC_FLG,
              SEC.MB_FLG,
              SEC.NET_ONLY_FLG,
              SEC.AWAC_PART_LYR,
              SEC.FF_COMP_NM,
              SEC.FF_PLCY_NBR,
              SEC.FF_EFF_DT,
              SEC.FF_EXP_DT,
              SEC.FF_PER_CLM_AMT,
              SEC.FF_ANN_AGG,
              SEC.FF_PREM,
              SEC.FF_PLCY_FORM,
              SEC.DAYS_TIL_PREM_DUE,
              SEC.EXT_RPTNG_PRD,
              SEC.OriginalCurrency,
              SEC.Aggregate_Liability_Limit,
              SEC.Aggregate_Liability_PartOf,
              SEC.Aggregate_Liability_Attach,
              SEC.Aggregate_Liability_Defense_InOut,
              SEC.Earthquake,
              SEC.AGG_Limits_per_Location_Project,
              SEC.AGG_Retention,
              SEC.Aggregate_Liability_Descript_01,
              SEC.Aggregare_Liability_Descript_02,
              SEC.Aggregate_Liability_ExchangeRate,
              SEC.AWAC_layer_ALAE,
              SEC.UL_layer_ALAE,
              SEC.SIR_layer_ALAE,
              SEC.AOP_Sublimit,
              SEC.AOP_Aggregate_Limit,
              SEC.AOP_Deductible,
              SEC.AOP_Deduct_Type,
              SEC.AOP__ExchangeRate,
              SEC.AOP_PD,
              SEC.AOP_Zone,
              SEC.AOP_BI,
              SEC.AOP_PER_ded,
              SEC.AOP_Min_Deductible,
              SEC.AOP_Max_Deductible,
              SEC.Acct_Values_Orig,
              SEC.Rate_Change,
              SEC.BII_Limit,
              SEC.BII_ExchangeRate,
              SEC.BII_Min,
              SEC.BII_Max,
              SEC.Buildings_Limit,
              SEC.Buildings_Min,
              SEC.Buildings_Max,
              SEC.Buildings_ExchangeRate,
              SEC.CA_EQ_Acct_Values_Orig,
              SEC.Reason_I_exposed_AWAC_capital,
              SEC.Contents_Limit,
              SEC.Contents_Min,
              SEC.Contents_Max,
              SEC.Contents_ExchangeRate,
              SEC.Loss_Record_5_year,
              SEC.Pollution_Code,
              SEC.Type_of_Count,
              SEC.Eff_Rate_Chg,
              SEC.Industry_Class,
              SEC.Alt_Exp_US,
              SEC.Alt_Exp_ROW,
              SEC.Layer_Number,
              SEC.Alt_Exposure_base_units,
              SEC.Flood_Occ_Limit,
              SEC.Flood_Agg_Limit,
              SEC.Flood_Deductible,
              SEC.Flood_ExchangeRate,
              SEC.Flood_PD,
              SEC.Flood_Zone,
              SEC.Flood_BI,
              SEC.Flood_PER_ded,
              SEC.Flood_Min_Deductible,
              SEC.Flooe_Max_Deductible,
              SEC.FL_TX_Acct_Values_Orig,
              SEC.AAL,
              SEC.FL_TX_ExchangeRate,
              SEC.Informational,
              SEC.Reinstatement_Type,
              SEC.Reinstatement_Number,
              SEC.Informational_ExchangeRate,
              SEC.Machinery_Breakdown_Sublimit,
              SEC.Machinery_Breakdown_Aggregate_Limit,
              SEC.Machinery_Breakdown_Deductible,
              SEC.Machinery_Breakdown_Deduct_Type,
              SEC.Machinery_Breakdown_PD,
              SEC.Machinery_Breakdown_Zone,
              SEC.Machinery_Breakdown_BI,
              SEC.Machinery_Breakdown_PER_ded,
              SEC.Machinery_Breakdown_Min_Deductible,
              SEC.Machinery_Breakdown_Max_Deductible,
              SEC.Machinery_Breakdown_ExchangeRate,
              SEC.Occurrence_Limit,
              SEC.Occurrence_PartOf,
              SEC.Occurrence_Attachment,
              SEC.Occurrence_ExchangeRate,
              SEC.Occurrence_Defense_InOut,
              SEC.OCC_Limits_per_Location_Project,
              SEC.Flood,
              SEC.DIC,
              SEC.Premium_100_PER,
              SEC.MB,
              SEC.OCC_Retention,
              SEC.AWAC_PER,
              SEC.EO_PER,
              SEC.Non_pay_Cancel,
              SEC.DO_PER,
              SEC.Other_PER,
              SEC.Occurrence_Layer_Number,
              SEC.Occurrence_Descript_01,
              SEC.Blended_Other_Description,
              SEC.Coverage,
              SEC.Occurrence_Descript_02,
              SEC.Other_Coverage,
              SEC.Deductible_Limit,
              SEC.Deductible_Min,
              SEC.Deductible_Max,
              SEC.Deductible_ExchangeRate,
              SEC.Property_Damage_Acct_Values_Orig,
              SEC.Average_Rates,
              SEC.Property_Damage_ExchangeRate,
              SEC.Prem_Adjustment_Frequency,
              SEC.Quake_Occ_Limit,
              SEC.Quake_Agg_Limit,
              SEC.Quake_Deductible,
              SEC.Quake_ExchangeRate,
              SEC.Quake_PD,
              SEC.Quake_Zone,
              SEC.Quake_BI,
              SEC.Quake_PER_ded,
              SEC.Quake_Min_Deductible,
              SEC.Quake_Max_Deductible,
              SEC.Per_Occurrence_Retention,
              SEC.Aggregate_Retention,
              SEC.Retention_ExchangeRate,
              SEC.Retention_Defense_InOut,
              SEC.RET_Limits_per_Location_Project,
              SEC.Reinsurance_Limit,
              SEC.Reinsurance_Deductible,
              SEC.Reinsurance_ExchangeRate,
              SEC.SelfInsuredRetention_Limit,
              SEC.SIR_Trigger,
              SEC.SIR_ExchangeRate,
              SEC.SIR_Descript_01,
              SEC.SIR_Descript_02,
              SEC.Aggregate_Sublimit_Amount,
              SEC.Aggregate_Sublimit_ExchangeRate,
              SEC.Aggregate_Sublimit_Part_of,
              SEC.Aggregate_Sublimit_Attachment,
              SEC.Aggregate_Sublimit_Defense_InOut,
              SEC.AGG_SUB_Limits_per_Location_Project,
              SEC.Non_Terrorism_Premium_100,
              SEC.AWAC_non_Terrorism_Premium,
              SEC.Terr_Prem_100,
              SEC.Terr_ExchangeRate,
              SEC.AWAC_Terr_Prem,
              SEC.TIV,
              SEC.TIV_ExchangeRate,
              SEC.Account_Description,
              SEC.Total_AWAC_G_Lim,
              SEC.Total_100_prem,
              SEC.Gross_Limit_USD,
              SEC.Total_100_Prem_USD,
              SEC.Total_AWAC_Prem_Orig,
              SEC.Total_AWAC_Prem_USD,
              SEC.Total_No_of_layers,
              SEC.AWAC_Per_Total,
              SEC.Wind_Occ_Limit,
              SEC.Wind_Agg_Limit,
              SEC.Wind_Deductible,
              SEC.Wind_PD,
              SEC.Wind_Zone,
              SEC.Wind_BI,
              SEC.Wind_Per_ded,
              SEC.Wind_Min_Deductible,
              SEC.Wind_Max_Deductible,
              SEC.Wind_ExchangeRate,
              SEC.ExtraExpense,
              SEC.ExtraExpense_ExchangeRate,
              SEC.NYFTZ,
              SEC.source_key FROM ( SELECT DISTINCT 
		
	         ROW_NUMBER() OVER ( PARTITION BY P.PolicyNumber + '_' + ISNULL(CAST(CAST(GenericInstanceNumber AS VARCHAR(5)) AS VARCHAR(5)),'0') + '_' + CAST(CoverageID AS VARCHAR(10)) ORDER BY p.GenericTransactionID DESC ) AS is_current ,
		 P.PolicyNumber AS PolicyCode
              ,P.PolicyNumber + '_' + ISNULL(CAST(CAST(GenericInstanceNumber AS VARCHAR(5)) AS VARCHAR(5)),'0')  AS SectionCode
              , P.PolicyNumber + '_' + ISNULL(CAST(CAST(GenericInstanceNumber AS VARCHAR(5)) AS VARCHAR(5)),'0') + '_' + CAST(CoverageID AS VARCHAR(10)) AS SectionDetailCode
              ,Lob.EDWSectionName AS [SectionDetailName]
              ,('00' + CAST(p.SubmissionID AS VARCHAR(1))) AS SectionDetailEndorsementNumber -- to come from policy, fill in later
              , CONVERT(VARCHAR(10), p.PolicyEffectiveDate, 101) AS [SectionDetailEndorsementStartDate]
              , CONVERT(VARCHAR(10), p.PolicyExpirationDate, 101) AS [SectionDetailEndorsementEndDate]
              ,lob.ProductCode AS [ProductCode]
              ,ISNULL(LOB.EDWSectionCode, 'Uncoded') AS [LOBCode] -- 2 rows if policy has two sections  (CCPROP & CCLIAB)
              ,'-9999' AS [PUCCode]
              ,NULL AS [PLCY_SD_CAPT]
              ,'Yes' AS [PLCY_SD_RECUR_FLG]  -- will need value for this, is policy renewable or recurring?
              ,NULL AS [PLCY_SD_FLG_5]
              ,NULL AS [PLCY_SD_FLG_6]
              ,'-9999' AS [PLCY_SD_CONST_CD]
              ,'NAMER' AS [PLCY_SD_RSK_LOC_CD]--risk region
              , ISNULL('USA', '-9999') AS [PLCY_SD_AREA_2_CD]--risk country, ent.CountryCode but they are all null currently
              ,Loc.be_cd AS [PLCY_SD_AREA_3_CD]--risk state
              ,'NAMER' AS [PLCY_SD_GEO_CLASS_CD]
              ,ISNULL(lob.SectionCode , 'Uncoded') AS [ProductGroup_SectionCode]  -- SectionCode from Vault lob mapping table
              , CONVERT(VARCHAR(10), P.PolicyEffectiveDate, 101) + ' 00:00:00' AS [Kalido_TransactionDateTime]  -- policy inception date
              ,NULL AS [CNTNT_VAL]
              ,NULL AS [CNTNT_VAL_USD]
              ,NULL AS [BI_VAL]
              ,NULL AS [BI_VAL_USD]
              ,NULL AS [CAEQ_VAL]
              ,NULL AS [CAEQ_VAL_USD]
              ,NULL AS [FL_TX_WIND_VAL]
              ,NULL AS [FL_TX_WIND_VAL_USD]
              ,NULL AS [CA_EQ_FLG]
              ,NULL AS [EQ_FLG]
              ,NULL AS [FLOOD_FLG]  -- flood coverage?
              ,NULL AS [DIC_FLG]
              ,NULL AS [MB_FLG] -- machinery breakdown
              ,NULL AS [NET_ONLY_FLG]
              ,NULL AS [AWAC_PART_LYR]
              ,NULL AS [FF_COMP_NM]
              ,NULL AS [FF_PLCY_NBR]
              ,NULL AS [FF_EFF_DT]
              ,NULL AS [FF_EXP_DT]
              ,NULL AS [FF_PER_CLM_AMT]
              ,NULL AS [FF_ANN_AGG]
              ,NULL AS [FF_PREM]
              ,NULL AS [FF_PLCY_FORM]
              ,NULL AS [DAYS_TIL_PREM_DUE]
              ,NULL AS [EXT_RPTNG_PRD]
              ,ISNULL('USD', 'Uncoded') AS [OriginalCurrency] 
              ,NULL AS [Aggregate_Liability_Limit] -- needed
              ,NULL AS [Aggregate_Liability_PartOf] -- needed
              ,NULL AS [Aggregate_Liability_Attach] -- needed
              ,NULL AS [Aggregate_Liability_Defense_InOut]
              ,NULL AS [Earthquake]
              ,NULL AS [AGG_Limits_per_Location_Project]
              ,NULL AS [AGG_Retention]
              ,NULL AS [Aggregate_Liability_Descript_01]
              ,NULL AS [Aggregare_Liability_Descript_02]
              ,NULL AS [Aggregate_Liability_ExchangeRate]
              ,NULL AS [AWAC_layer_ALAE]
              ,NULL AS [UL_layer_ALAE]
              ,NULL AS [SIR_layer_ALAE]
              ,NULL AS [AOP_Sublimit]  -- any other peril
              ,NULL AS [AOP_Aggregate_Limit]
              ,NULL AS [AOP_Deductible]
              ,NULL AS [AOP_Deduct_Type]
              ,NULL AS [AOP__ExchangeRate]
              ,NULL AS [AOP_PD]
              ,NULL AS [AOP_Zone]
              ,NULL AS [AOP_BI]
              ,NULL AS [AOP_PER_ded]
              ,NULL AS [AOP_Min_Deductible]
              ,NULL AS [AOP_Max_Deductible]
              ,NULL AS [Acct_Values_Orig]
              ,NULL AS [Rate_Change]
              ,NULL AS [BII_Limit]
              ,NULL AS [BII_ExchangeRate]
              ,NULL AS [BII_Min]
              ,NULL AS [BII_Max]
              ,NULL AS [Buildings_Limit]
              ,NULL AS [Buildings_Min]
              ,NULL AS [Buildings_Max]
              ,NULL AS [Buildings_ExchangeRate]
              ,NULL AS [CA_EQ_Acct_Values_Orig]
              ,NULL AS [Reason_I_exposed_AWAC_capital]
              ,NULL AS [Contents_Limit]
              ,NULL AS [Contents_Min]
              ,NULL AS [Contents_Max]
              ,NULL AS [Contents_ExchangeRate]
              ,NULL AS [Loss_Record_5_year]
              ,NULL AS [Pollution_Code]
              ,NULL AS [Type_of_Count]
              ,NULL AS [Eff_Rate_Chg]
              ,NULL AS [Industry_Class]
              ,NULL AS [Alt_Exp_US]
              ,NULL AS [Alt_Exp_ROW]
              ,NULL AS [Layer_Number]
              ,NULL AS [Alt_Exposure_base_units]
              ,NULL AS [Flood_Occ_Limit]
              ,NULL AS [Flood_Agg_Limit]
              ,NULL AS [Flood_Deductible]
              ,NULL AS [Flood_ExchangeRate]
              ,NULL AS [Flood_PD]
              ,NULL AS [Flood_Zone]
              ,NULL AS [Flood_BI]
              ,NULL AS [Flood_PER_ded]
              ,NULL AS [Flood_Min_Deductible]
              ,NULL AS [Flooe_Max_Deductible]
              ,NULL AS [FL_TX_Acct_Values_Orig]
              ,NULL AS [AAL]
              ,NULL AS [FL_TX_ExchangeRate]
              ,NULL AS [Informational]
              ,NULL AS [Reinstatement_Type]
              ,NULL AS [Reinstatement_Number]
              ,NULL AS [Informational_ExchangeRate]
              ,NULL AS [Machinery_Breakdown_Sublimit]
              ,NULL AS [Machinery_Breakdown_Aggregate_Limit]
              ,NULL AS [Machinery_Breakdown_Deductible]
              ,NULL AS [Machinery_Breakdown_Deduct_Type]
              ,NULL AS [Machinery_Breakdown_PD]
              ,NULL AS [Machinery_Breakdown_Zone]
              ,NULL AS [Machinery_Breakdown_BI]
              ,NULL AS [Machinery_Breakdown_PER_ded]
              ,NULL AS [Machinery_Breakdown_Min_Deductible]
              ,NULL AS [Machinery_Breakdown_Max_Deductible]
              ,NULL AS [Machinery_Breakdown_ExchangeRate]
              ,NULL AS [Occurrence_Limit]  -- needed
              ,NULL AS [Occurrence_PartOf]
              ,NULL AS [Occurrence_Attachment]
              ,NULL AS [Occurrence_ExchangeRate]
              ,NULL AS [Occurrence_Defense_InOut]
              ,NULL AS [OCC_Limits_per_Location_Project]
              ,NULL AS [Flood]
              ,NULL AS [DIC]
              ,NULL AS [Premium_100_PER]
              ,NULL AS [MB]
              ,NULL AS [OCC_Retention]
              ,NULL AS [AWAC_PER]
              ,NULL AS [EO_PER]
              ,NULL AS [Non_pay_Cancel]
              ,NULL AS [DO_PER]
              ,NULL AS [Other_PER]
              ,NULL AS [Occurrence_Layer_Number]
              ,NULL AS [Occurrence_Descript_01]
              ,NULL AS [Blended_Other_Description]
              ,NULL AS [Coverage]
              ,NULL AS [Occurrence_Descript_02]
              ,NULL AS [Other_Coverage]
              ,NULL AS [Deductible_Limit]
              ,NULL AS [Deductible_Min]
              ,NULL AS [Deductible_Max]
              ,NULL AS [Deductible_ExchangeRate]
              ,NULL AS [Property_Damage_Acct_Values_Orig]
              ,NULL AS [Average_Rates]
              ,NULL AS [Property_Damage_ExchangeRate]
              ,NULL AS [Prem_Adjustment_Frequency]
              ,NULL AS [Quake_Occ_Limit]
              ,NULL AS [Quake_Agg_Limit]
              ,NULL AS [Quake_Deductible]
              ,NULL AS [Quake_ExchangeRate]
              ,NULL AS [Quake_PD]
              ,NULL AS [Quake_Zone]
              ,NULL AS [Quake_BI]
              ,NULL AS [Quake_PER_ded]
              ,NULL AS [Quake_Min_Deductible]
              ,NULL AS [Quake_Max_Deductible]
              ,NULL AS [Per_Occurrence_Retention]
              ,NULL AS [Aggregate_Retention]
              ,NULL AS [Retention_ExchangeRate]
              ,NULL AS [Retention_Defense_InOut]
              ,NULL AS [RET_Limits_per_Location_Project]
              ,NULL AS [Reinsurance_Limit]
              ,NULL AS [Reinsurance_Deductible]
              ,NULL AS [Reinsurance_ExchangeRate]
              ,NULL AS [SelfInsuredRetention_Limit]
              ,NULL AS [SIR_Trigger]
              ,NULL AS [SIR_ExchangeRate]
              ,NULL AS [SIR_Descript_01]
              ,NULL AS [SIR_Descript_02]
              ,NULL AS [Aggregate_Sublimit_Amount]
              ,NULL AS [Aggregate_Sublimit_ExchangeRate]
              ,NULL AS [Aggregate_Sublimit_Part_of]
              ,NULL AS [Aggregate_Sublimit_Attachment]
              ,NULL AS [Aggregate_Sublimit_Defense_InOut]
              ,NULL AS [AGG_SUB_Limits_per_Location_Project]
              ,NULL AS [Non_Terrorism_Premium_100]
              ,NULL AS [AWAC_non_Terrorism_Premium]
              ,NULL AS [Terr_Prem_100]
              ,NULL AS [Terr_ExchangeRate]
              ,NULL AS [AWAC_Terr_Prem]
              ,NULL AS [TIV]
              ,NULL AS [TIV_ExchangeRate]
              ,NULL AS [Account_Description]
              ,NULL AS [Total_AWAC_G_Lim]
              ,NULL AS [Total_100_prem]
              ,NULL AS [Gross_Limit_USD]
              ,NULL AS [Total_100_Prem_USD]
              ,NULL AS [Total_AWAC_Prem_Orig]
              ,NULL AS [Total_AWAC_Prem_USD]
              ,NULL AS [Total_No_of_layers]
              ,NULL AS [AWAC_Per_Total]
              ,NULL AS [Wind_Occ_Limit]
              ,NULL AS [Wind_Agg_Limit]
              ,NULL AS [Wind_Deductible]
              ,NULL AS [Wind_PD]
              ,NULL AS [Wind_Zone]
              ,NULL AS [Wind_BI]
              ,NULL AS [Wind_Per_ded]
              ,NULL AS [Wind_Min_Deductible]
              ,NULL AS [Wind_Max_Deductible]
              ,NULL AS [Wind_ExchangeRate]
              ,NULL AS [ExtraExpense]
              ,NULL AS [ExtraExpense_ExchangeRate]
              ,NULL AS [NYFTZ]
              ,@source_key AS [source_key]
        
              
        FROM  
			   AW_SRC.VAULT.Submission p
		  INNER JOIN  (SELECT PolicyNumber,  GenericTransactionID   FROM  AW_SRC.VAULT.Submission S  WHERE Row_Status='Processed' 
			GROUP BY PolicyNumber,  GenericTransactionID) F ON   p.PolicyNumber = F.PolicyNumber
			INNER join AW_SRC.VAULT.Coveragetrx c ON c.GenericTransactionID = F.GenericTransactionID 
			LEFT JOIN
				 
			DM_DataStandard.VAULT.MAP_VAULT_LOB lob 
		ON 
			lob.ProductName = p.ProductCode AND lob.OneshieldCovID =c.CoverageID
						LEFT JOIN [AW_STG].[kalido].[att_risk_loc_st] Loc
			ON c.StateProvince=Loc.be_name
			WHERE P.Row_Status='Processed'  AND p.Inserted_Date >GETDATE()-75
			) SEC where is_current=1	 
        --set risk location country
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#SectionRiskLocation') )
        DROP TABLE #SectionRiskLocation;

      --  SELECT SectionDetailCode, SUBSTRING(SectionDetailCode, 1, ((CHARINDEX('_', SectionDetailCode)) - 1)) AS PolicyCode
      --  , REVERSE(SUBSTRING((REVERSE(SectionDetailCode)), 1, ((CHARINDEX('_', REVERSE(SectionDetailCode))) - 1))) AS LocationCode
      --  , CAST(NULL AS varchar(20)) AS RiskLocationCountry
      --INTO #SectionRiskLocation
      --  FROM EDW_Staging.vault.SectionDetail sd
		
      --  UPDATE sd
      --  SET sd.PLCY_SD_AREA_2_CD = CASE WHEN ent.TaxCountry = 'GB' THEN 'UK' WHEN ent.TaxCountry = 'GBCI' THEN 'CI' WHEN ent.TaxCountry = 'GBIM' THEN 'INM'  ELSE 'UK' END
      --  FROM EDW_Staging.websure.SectionDetail sd
      --  JOIN #SectionRiskLocation sdt
      --  ON sd.SectionDetailCode = sdt.SectionDetailCode
      --  LEFT JOIN aw_stg.websure.qryEDW_PolicyInsuredEntity ent
      --  ON sdt.PolicyCode = CAST(ent.PolicyCode AS VARCHAR(10))
      --  AND sdt.LocationCode = ent.LocationCode
		
		DELETE FROM [EDW_Staging].[vault].SectionDetail WHERE PolicyCode NOT IN (SELECT PolicyCode FROM [EDW_Staging].[vault].[Policy])

 		--
		--  START CODE BLOCK TO GET RD CODES AND LIMITS
		--

	--First populate a temporary table with our policies and section codes
--		IF EXISTS ( SELECT  *
--					FROM    tempdb.dbo.sysobjects
--					WHERE   id = OBJECT_ID('tempdb.dbo.#PoliciesAndSectionCodes') )
--			DROP TABLE #PoliciesAndSectionCodes;

--        SELECT DISTINCT (CAST(wpolicy.PolicyCode AS VARCHAR)) AS PolicyCode
--		    , (LTRIM(RTRIM((CAST(ISNULL((NULLIF(wpolicy.CertificateNumber, '')), '-9999') AS  VARCHAR(15)))))) AS CertificateNumber
--            , SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) AS SectionCode
--			, CAST(NULL AS VARCHAR(100)) AS REINSDESIGNATIONCODE2
--			, CAST(NULL AS VARCHAR(100)) AS Limit
--			, CAST(NULL AS VARCHAR(100)) AS OCC_PARTOF
--			, CAST(NULL AS VARCHAR(100)) AS OCC_LIMIT
--			, CAST(NULL AS VARCHAR(100)) AS OCC_ATTACH
--			, CAST(NULL AS VARCHAR(100)) AS SIR_LIMIT
--		INTO #PoliciesAndSectionCodes
--		FROM aw_stg.websure.qryEDW_Policy wpolicy
--        JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem
--        ON qItem.PolicyCode = wpolicy.PolicyCode
--		AND qitem.Premium != 0
--        WHERE 1 = 1
--        AND wpolicy.SchemeCode IN (612, 672)
--		AND wpolicy.CoverFrom  >= '2017-12-16'
--		AND qItem.PremiumID IS NOT NULL

--		--
--		-- Reinsurance Designation Code
--		--

--		UPDATE wpolicy
--			SET REINSDESIGNATIONCODE2 = CASE
--			    WHEN SectionCode = 'BD' THEN ext.ExtraInfo45  -- 'Book Debts' AKA Bad Debts
--				WHEN SectionCode = 'BI' THEN ext.ExtraInfo45  -- 'BI Perils' - Business Interruption
--				WHEN SectionCode = 'CLE' THEN ext.ExtraInfo45 -- 'CLE' - Commercial Legal Expenses
--				WHEN SectionCode = 'CLL' THEN ext.ExtraInfo39  -- 'D && O' - Corporate Legal Liability
--				WHEN SectionCode = 'CP' THEN ext.ExtraInfo46  -- 'CAR' - Contract Plant
--				WHEN SectionCode = 'CW' THEN ext.ExtraInfo45  -- 'CAR' - Contract Works
--				WHEN SectionCode = 'CY' THEN ext.ExtraInfo45  -- Cyber
--				WHEN SectionCode = 'DO' THEN ext.ExtraInfo37  -- 'D && O' - Directors and Officers
--				WHEN SectionCode = 'EL' THEN ext.ExtraInfo45  -- 'Liability' - Employers Liability
--				WHEN SectionCode = 'EPL' THEN ext.ExtraInfo38  -- 'D && O' - Employment Practices Liability Section
--				WHEN SectionCode = 'GIT' THEN ext.ExtraInfo45  -- Goods In Transit
--				WHEN SectionCode = 'HE' THEN ext.ExtraInfo45  -- Healthcare
--				WHEN SectionCode = 'MB' THEN ext.ExtraInfo45  -- Machinery Breakdown/Engineering
--				WHEN SectionCode = 'MY' THEN ext.ExtraInfo45  -- Money
--				WHEN SectionCode = 'PA' THEN ext.ExtraInfo48  -- 'Liability' - Personal Accident
--				WHEN SectionCode = 'PD' THEN ext.ExtraInfo45  -- 'PD Perils' - Property Damage
--				WHEN SectionCode = 'PI' THEN ext.ExtraInfo45  -- 'PI Q' - Professional Indemnity
--				WHEN SectionCode = 'PL' THEN ext.ExtraInfo46  -- 'Liability' - Public Liability
--				WHEN SectionCode = 'PR' THEN ext.ExtraInfo47  -- 'Liability' - Products Liability
--				WHEN SectionCode = 'SIAR' THEN ext.ExtraInfo46  -- 'PD Perils' - Specified Items All Risks
--				WHEN SectionCode = 'TR' THEN ext.ExtraInfo45  -- 'TER' - Terrorism
--				WHEN SectionCode = 'ZZ' THEN ext.ExtraInfo45  -- Policy Adjustments
--				ELSE ext.ExtraInfo45
--			END --AS REINSDESIGNATIONCODE2
--		FROM #PoliciesAndSectionCodes wpolicy
--		LEFT JOIN aw_stg.websure.tblExtraInfo ext   -- we have no ZZ section code in tblExtraInfo
--			ON ext.RecordID = wpolicy.PolicyCode
--		AND CASE
--			    WHEN wpolicy.SectionCode = 'BD' THEN 'Book Debts'
--				WHEN wpolicy.SectionCode = 'CP' THEN 'CAR'
--				WHEN wpolicy.SectionCode = 'CW' THEN 'CAR'
--				WHEN wpolicy.SectionCode = 'CY' THEN 'Cyber'
--				WHEN wpolicy.SectionCode = 'HE' THEN 'Healthcare'
--				WHEN wpolicy.SectionCode = 'EL' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PA' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PL' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PR' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'TR' THEN 'Terror'
--				WHEN wpolicy.SectionCode = 'PI' THEN 'PI Q'
--		ELSE wpolicy.SectionCode END = ext.TabName
--        WHERE 1 = 1

--		--
--		-- Limits - different method for acquiring limit for each section...
--		--
--		UPDATE wpolicy
--			SET Limit = CASE
--			    --WHEN SectionCode = 'BD' THEN ext.ExtraNumeric10  -- 'Book Debts' AKA Bad Debts -- handled differently
--				--WHEN SectionCode = 'BI' THEN ext.ExtraNumeric1  -- 'BI Perils' - Business Interruption  -- handled differently
--				WHEN SectionCode = 'CLE' THEN ext.ExtraNumeric2 -- 'CLE' - Commercial Legal Expenses
--				--WHEN SectionCode = 'CLL' THEN ext.ExtraInfo10  -- 'D && O' - Corporate Legal Liability  -- text
--				WHEN SectionCode = 'CP' THEN ext.ExtraNumeric10 + ExtraNumeric8  -- 'CAR' - Contract Plant
--				WHEN SectionCode = 'CW' THEN ext.ExtraNumeric2  -- 'CAR' - Contract Works
--				--WHEN SectionCode = 'CY' THEN ext.ExtraInfo1  -- Cyber  -- text
--				--WHEN SectionCode = 'DO' THEN ext.ExtraInfo2  -- 'D && O' - Directors and Officers  -- text
--				--WHEN SectionCode = 'EL' THEN ext.ExtraInfo7  -- 'Liability' - Employers Liability  -- text
--			--  WHEN SectionCode = 'EPL' THEN ext.ExtraInfo1  -- 'D && O' - Employment Practices Liability Section  -- text
--				WHEN SectionCode = 'GIT' THEN ext.ExtraNumeric1  -- Goods In Transit
--				WHEN SectionCode = 'HE' THEN ext.ExtraNumeric2  -- Healthcare
--				WHEN SectionCode = 'MB' THEN ext.ExtraNumeric1  -- Machinery Breakdown/Engineering
--				WHEN SectionCode = 'MY' THEN ext.ExtraNumeric4  -- Money
--				WHEN SectionCode = 'PA' THEN ext.ExtraNumeric5  -- 'Liability' - Personal Accident
--				WHEN SectionCode = 'PD' THEN ext.ExtraNumeric10  -- 'PD Perils' - Property Damage
--				WHEN SectionCode = 'PI' THEN ext.ExtraNumeric1  -- 'PI Q' - Professional Indemnity
--	--		  WHEN SectionCode = 'PL' THEN ext.ExtraInfo4  -- 'Liability' - Public Liability  -- text
----			  WHEN SectionCode = 'PR' THEN ext.ExtraInfo12  -- 'Liability' - Products Liability  -- text
----				  WHEN SectionCode = 'SIAR' THEN ext.ExtraInfo46  -- 'PD Perils' - Specified Items All Risks -- handled differently
--				WHEN SectionCode = 'TR' THEN ext.ExtraNumeric10  -- 'TER' - Terrorism
--				WHEN SectionCode = 'ZZ' THEN NULL  -- Policy Adjustments
--				ELSE NULL
--			END --AS Limit
--		FROM #PoliciesAndSectionCodes wpolicy
--		JOIN aw_stg.websure.tblExtraInfo ext   -- we have no ZZ section code in tblExtraInfo
--		ON ext.RecordID = wpolicy.PolicyCode
--		AND CASE
--			    WHEN wpolicy.SectionCode = 'BD' THEN 'Book Debts'
--				WHEN wpolicy.SectionCode = 'CP' THEN 'CAR'
--				WHEN wpolicy.SectionCode = 'CW' THEN 'CAR'
--				WHEN wpolicy.SectionCode = 'CY' THEN 'Cyber'
--				WHEN wpolicy.SectionCode = 'HE' THEN 'Healthcare'
--				WHEN wpolicy.SectionCode = 'EL' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PA' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PL' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PR' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'TR' THEN 'Terror'
--				WHEN wpolicy.SectionCode = 'PI' THEN 'PI Q'
--		ELSE wpolicy.SectionCode END = ext.TabName
--        WHERE 1 = 1
--		AND wpolicy.Limit IS NULL

--		--different update for text fields
--		UPDATE wpolicy
--			SET Limit = CASE
--				WHEN SectionCode = 'CLL' THEN REPLACE(ext.ExtraInfo10, 'K', '000')  -- 'D && O' - Corporate Legal Liability  -- text
--				WHEN SectionCode = 'CY' THEN REPLACE(ext.ExtraInfo1, 'K', '000')  -- Cyber  -- text
--				WHEN SectionCode = 'DO' THEN REPLACE(ext.ExtraInfo2, 'K', '000')  -- 'D && O' - Directors and Officers  -- text
--				WHEN SectionCode = 'EL' THEN REPLACE(ext.ExtraInfo7, 'K', '000')  -- 'Liability' - Employers Liability  -- text
--				WHEN SectionCode = 'EPL' THEN REPLACE(ext.ExtraInfo1, 'K', '000')  -- 'D && O' - Employment Practices Liability Section  -- text
--				WHEN SectionCode = 'PL' THEN REPLACE(ext.ExtraInfo4, 'K', '000')  -- 'Liability' - Public Liability  -- text
--				WHEN SectionCode = 'PR' THEN REPLACE(ext.ExtraInfo12, 'K', '000')  -- 'Liability' - Products Liability  -- text
--				ELSE NULL
--			END --AS Limit
--		FROM #PoliciesAndSectionCodes wpolicy
--		JOIN aw_stg.websure.tblExtraInfo ext   -- we have no ZZ section code in tblExtraInfo
--		ON ext.RecordID = wpolicy.PolicyCode
--		AND CASE
--			    WHEN wpolicy.SectionCode = 'BD' THEN 'Book Debts'
--				WHEN wpolicy.SectionCode = 'CP' THEN 'CAR'
--				WHEN wpolicy.SectionCode = 'CW' THEN 'CAR'
--				WHEN wpolicy.SectionCode = 'CY' THEN 'Cyber'
--				WHEN wpolicy.SectionCode = 'HE' THEN 'Healthcare'
--				WHEN wpolicy.SectionCode = 'EL' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PA' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PL' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'PR' THEN 'Liability'
--				WHEN wpolicy.SectionCode = 'TR' THEN 'Terror'
--				WHEN wpolicy.SectionCode = 'PI' THEN 'PI Q'
--		ELSE wpolicy.SectionCode END = ext.TabName
--        WHERE 1 = 1
--		AND wpolicy.Limit IS NULL  -- be careful not to overwrite limits we've already obtained


--		--BI limits - Limit
--        IF EXISTS (SELECT  *
--						FROM    tempdb.dbo.sysobjects
--						WHERE   id = OBJECT_ID('tempdb.dbo.#BILimitsByPolicy') )
--				DROP TABLE #BILimitsByPolicy;

--		--different update for BI Perils, sum of ExtraNumeric1
--		SELECT RecordID AS PolicyCode
--		, 'BI' AS SectionCode
--		, SUM(ISNULL(ExtraNumeric1, 0)) AS Limit
--		INTO #BILimitsByPolicy
--		FROM aw_stg.websure.tblExtraInfo
--		WHERE TabName = 'BI'
--		GROUP BY RecordID
--		UPDATE wpolicy
--			SET Limit = ext.Limit
--		FROM #PoliciesAndSectionCodes wpolicy
--		JOIN #BILimitsByPolicy ext
--		ON ext.PolicyCode = wpolicy.PolicyCode
--		AND wpolicy.SectionCode = ext.SectionCode
--        WHERE 1 = 1
--		AND wpolicy.SectionCode = 'BI'

--		--BD limits ('Book Debts') - sum of SuminsuredChange in tblTrans
--		IF EXISTS (SELECT  *
--				FROM    tempdb.dbo.sysobjects
--				WHERE   id = OBJECT_ID('tempdb.dbo.#BDLimitsByPolicy') )
--		DROP TABLE #BDLimitsByPolicy;

--		SELECT PolicyID AS PolicyCode
--		, 'BD' AS SectionCode
--		, SUM(SuminsuredChange) AS Limit
--		INTO #BDLimitsByPolicy
--		FROM aw_stg.websure.tblTrans
--		WHERE InsuredName = 'Book Debts'
--		GROUP BY PolicyID

--		UPDATE wpolicy
--			SET Limit = ext.Limit

--		FROM #PoliciesAndSectionCodes wpolicy
--		JOIN #BDLimitsByPolicy ext
--		ON ext.PolicyCode = wpolicy.PolicyCode
--		AND wpolicy.SectionCode = ext.SectionCode
--        WHERE 1 = 1
--		AND wpolicy.SectionCode = 'BD'

--		--SIAR limits ('Specified Items All Risks') - sum of SuminsuredChange in tblTrans
--		IF EXISTS ( SELECT  *
--				FROM    tempdb.dbo.sysobjects
--				WHERE   id = OBJECT_ID('tempdb.dbo.#SIARLimitsByPolicy') )
--		DROP TABLE #SIARLimitsByPolicy;

--		SELECT PolicyID AS PolicyCode
--		, 'SIAR' AS SectionCode
--		, SUM(SuminsuredChange) AS Limit
--		INTO #SIARLimitsByPolicy
--		FROM aw_stg.websure.tblTrans
--		WHERE InsuredName = 'Specified Items All Risks'
--		GROUP BY PolicyID

--		UPDATE wpolicy
--		SET Limit = ext.Limit
--		FROM #PoliciesAndSectionCodes wpolicy
--		JOIN #SIARLimitsByPolicy ext
--		ON ext.PolicyCode = wpolicy.PolicyCode
--		AND wpolicy.SectionCode = ext.SectionCode
--        WHERE 1 = 1
--		AND wpolicy.SectionCode = 'SIAR'

--		--Standardise the format of the Limit string
--		UPDATE #PoliciesAndSectionCodes
--		SET Limit = SUBSTRING(Limit, 0, (CHARINDEX('.', Limit, 0)))
--		WHERE CHARINDEX('.', Limit, 0) != 0

--		--Store null for empty string
--		--UPDATE #PoliciesAndSectionCodes
--		--SET OCC_PARTOF = NULL
--		--WHERE OCC_PARTOF = ''

--	--	OCC_PARTOF = Total OCC_LIMIT

--		UPDATE lim
--		SET [OCC_PARTOF] = lim.[Limit]
--		FROM #PoliciesAndSectionCodes lim
--		JOIN (SELECT DISTINCT pol.[PolicyCode]
--			,pol.[CertificateNumber]
--			,pol.[SchemeCode]
--			,pol.[ContractCode]
--			,trans.[SplitID]
--			,(pol.[ExtraNumeric7] / 100) AS WrittenLine
--		FROM [AW_STG].[websure].[qryEDW_Policy] pol
--		INNER JOIN [AW_STG].[websure].[tblTrans] trans
--			ON trans.[PolicyID] = pol.[PolicyCode] 
--			AND trans.[ContractID] = pol.[ContractCode]
--		WHERE pol.[ExtraNumeric7] IS NOT NULL
--		AND pol.[SchemeCode] IN (612, 672)) Occ3
--			ON lim.[PolicyCode] = Occ3.[PolicyCode]
--			AND lim.[CertificateNumber] = Occ3.[CertificateNumber]
--			AND Occ3.[SplitID] = lim.[SectionCode]

--		UPDATE sd
--		SET sd.[Occurrence_PartOf] = lim.[OCC_PARTOF]
--		FROM EDW_Staging.Websure.SectionDetail sd
--		JOIN #PoliciesAndSectionCodes lim
--		ON sd.PolicyCode = (lim.CertificateNumber + '/' + lim.PolicyCode)
--		AND sd.SectionCode = (lim.CertificateNumber + '/' + lim.PolicyCode + '_' + lim.SectionCode)
--		WHERE lim.[OCC_PARTOF] IS NOT NULL

--	--	OCC_LIMIT = OCC_PART_OF * written line

--		UPDATE lim
--		SET [OCC_LIMIT] = (lim.[Limit] * Occ3.[WrittenLine]) 
--		FROM #PoliciesAndSectionCodes lim
--		JOIN (SELECT DISTINCT pol.[PolicyCode]
--			,pol.[CertificateNumber]
--			,pol.[SchemeCode]
--			,pol.[ContractCode]
--			,trans.[SplitID]
--			,(pol.[ExtraNumeric7] / 100) AS WrittenLine
--		FROM [AW_STG].[websure].[qryEDW_Policy] pol
--		INNER JOIN [AW_STG].[websure].[tblTrans] trans
--			ON trans.[PolicyID] = pol.[PolicyCode] 
--			AND trans.[ContractID] = pol.[ContractCode]
--		WHERE pol.[ExtraNumeric7] IS NOT NULL
--		AND pol.[SchemeCode] IN (612, 672)) Occ3
--			ON lim.[PolicyCode] = Occ3.[PolicyCode]
--			AND lim.[CertificateNumber] = Occ3.[CertificateNumber]
--			AND Occ3.[SplitID] = lim.[SectionCode]
--			AND Occ3.[WrittenLine] IS NOT NULL

--		UPDATE sd
--		SET sd.[Occurrence_Limit] = lim.[OCC_LIMIT]
--		FROM EDW_Staging.Websure.SectionDetail sd
--		JOIN #PoliciesAndSectionCodes lim
--		ON sd.PolicyCode = (lim.CertificateNumber + '/' + lim.PolicyCode)
--		AND sd.SectionCode = (lim.CertificateNumber + '/' + lim.PolicyCode + '_' + lim.SectionCode)
--		WHERE lim.[OCC_LIMIT] IS NOT NULL


--	--	OCC_ATTACH

--		UPDATE lim
--		SET [OCC_ATTACH] = Occ1.[OCC_ATTACH]
--		FROM #PoliciesAndSectionCodes lim
--		JOIN (SELECT DISTINCT pol.[PolicyCode]
--			  ,pol.[CertificateNumber]	
--			  ,SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END) AS PremiumID
--			  ,xs.[Amount] AS OCC_ATTACH
--		FROM [AW_STG].[websure].[qryEDW_Policy] pol
--		INNER JOIN [AW_STG].[websure].[tblPolicyXSLimit] xs
--			ON pol.[PolicyCode] = xs.[PolicyID]
--		INNER JOIN [AW_STG].[websure].[tblTrans] trans
--			ON trans.[PolicyID] = pol.[PolicyCode] 
--			AND trans.[ContractID] = pol.[ContractCode]
--		INNER JOIN [AW_STG].[websure].[qryEDW_PolicyInsuredItem] ins
--			ON ins.[PolicyCode] = pol.[PolicyCode]
--			AND ins.[SchemeCode] = pol.[SchemeCode]
--		WHERE 1=1
--		AND xs.[XSLimitItem] = 'Attachment'
--		AND xs.[TableName] = 'tblSection'
--		AND pol.[CoverFrom] >= '2017-12-16'
--		AND pol.[SchemeCode] IN (612, 672)
--		AND ins.[Premium] <> 0
--		AND xs.[Amount] <> 0
--			) Occ1
--		ON lim.[PolicyCode] = Occ1.[PolicyCode]
--		AND lim.[CertificateNumber] = Occ1.[CertificateNumber]
--		AND lim.[SectionCode] = Occ1.[PremiumID]

--		UPDATE sd
--		SET [Occurrence_Attachment] = lim.[OCC_ATTACH]
--		FROM EDW_Staging.Websure.SectionDetail sd
--		JOIN #PoliciesAndSectionCodes lim
--		ON sd.PolicyCode = (lim.CertificateNumber + '/' + lim.PolicyCode)
--		AND sd.SectionCode = (lim.CertificateNumber + '/' + lim.PolicyCode + '_' + lim.SectionCode)

--	--	SIR

--		UPDATE lim
--		SET [SIR_LIMIT] = Occ2.[SIR_LIMIT]
--		FROM #PoliciesAndSectionCodes lim
--		JOIN (SELECT DISTINCT pl.[PolicyID] AS PolicyCode, pol.[CertificateNumber]
--		,SUBSTRING(LEFT(ins.[PremiumID], 4), 1, CASE WHEN (CHARINDEX(' ', ins.[PremiumID]) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', ins.[PremiumID]) - 1) END) AS PremiumID
--		, pl.[Amount] AS SIR_LIMIT
--		FROM [AW_STG].[websure].[tblPolicyXSLimit] pl
--		LEFT JOIN [AW_STG].[websure].[tblSection] ts
--			ON ts.[SectionID] = pl.[ParentKey]
--		LEFT JOIN [AW_STG].[websure].[qryEDW_Policy] pol
--			ON pol.[PolicyCode] = pl.[PolicyID]
--		LEFT JOIN [AW_STG].[websure].[qryEDW_PolicyInsuredItem] ins
--			ON ins.[PolicyCode] = pl.[PolicyID]
--		WHERE pl.[XSLimitItem] = 'Excess to this section'
--		AND pl.[TableName] = 'tblSection'
--		AND ts.[SchemeID] IN (612, 672)
--		AND pol.[CoverFrom] >= '2017-12-16'
--		AND ins.[Premium] <> 0) Occ2
--		ON lim.[PolicyCode] = Occ2.[PolicyCode]
--		AND lim.[CertificateNumber] = Occ2.[CertificateNumber]
--		AND lim.[SectionCode] = Occ2.[PremiumID]

--		UPDATE sd
--		SET [SelfInsuredRetention_Limit] = lim.[SIR_LIMIT]
--		FROM EDW_Staging.Websure.SectionDetail sd
--		JOIN #PoliciesAndSectionCodes lim
--		ON sd.PolicyCode = (lim.CertificateNumber + '/' + lim.PolicyCode)
--		AND sd.SectionCode = (lim.CertificateNumber + '/' + lim.PolicyCode + '_' + lim.SectionCode)

--        --
--		--  END CODE BLOCK TO GET RD CODES AND LIMITS
--		--

--        --
--		--  START CODE BLOCK TO GET EXCHANGE RATES FOR LIMITS
--		--

--       --determine the correct accounting period, we'll use this to get the appropriate exchange rate
--       IF EXISTS ( SELECT  *
--                    FROM    tempdb.dbo.sysobjects
--                    WHERE   id = OBJECT_ID('tempdb.dbo.#AccountingPeriods') )
--        DROP TABLE #AccountingPeriods;

       SELECT ap_previous.accounting_period_close_date AS MonthStartDateTime
       , lme.ReportingMonth AS ReportingMonth
       , ap.accounting_period_close_date AS MonthEndDateTime
       INTO #AccountingPeriods
       FROM EDW_PREPROD.dbo.accounting_periods ap
       LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap_previous
       ON (ap.accounting_period_key - 1)  = (ap_previous.accounting_period_key) 
       LEFT JOIN EDW_PREPROD.dbo.LOOKUP_MONTH_END lme_previous
       ON CAST(ap_previous.accounting_period_close_date AS DATE) = lme_previous.CloseDate
       LEFT JOIN EDW_PREPROD.dbo.LOOKUP_MONTH_END lme
       ON CAST(ap.accounting_period_close_date AS DATE) = lme.CloseDate
       LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap_next
       ON (ap.accounting_period_key + 1)  = (ap_next.accounting_period_key) 
       LEFT JOIN EDW_PREPROD.dbo.LOOKUP_MONTH_END lme_next
       ON CAST(ap_next.accounting_period_close_date AS DATE) = lme_next.CloseDate

--       --SELECT * FROM #AccountingPeriods


		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)	FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

		/*
		SELECT
		--DISTINCT
		 sd.SectionDetailCode, sd.Kalido_TransactionDateTime  --  this is our date field to determine the exchange rate
		, ap.ReportingMonth
		, OriginalCurrency
		, ex.ExchangeRate
		FROM EDW_Staging.Websure.SectionDetail sd
        LEFT JOIN #AccountingPeriods ap
        ON sd.Kalido_TransactionDateTime BETWEEN ap.MonthStartDateTime AND ap.MonthEndDateTime
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
        ON sd.OriginalCurrency = ex.CurrencyCode COLLATE DATABASE_DEFAULT
		AND ex.JoinMonth = (CASE WHEN ap.ReportingMonth > @max_available_rate_date THEN @max_available_rate_date ELSE ap.ReportingMonth END ) COLLATE DATABASE_DEFAULT
        WHERE sd.Occurrence_Limit IS NOT NULL
		ORDER BY sd.Kalido_TransactionDateTime
		*/

		UPDATE sd
		-- sd.SectionDetailCode, sd.Kalido_TransactionDateTime  --  this is our date field to determine the exchange rate
		--, ap.ReportingMonth
		--, OriginalCurrency
		SET Occurrence_ExchangeRate = ex.ExchangeRate
		, Aggregate_Liability_ExchangeRate = ex.ExchangeRate
		FROM EDW_Staging.vault.SectionDetail sd
        LEFT JOIN #AccountingPeriods ap
        ON sd.Kalido_TransactionDateTime BETWEEN ap.MonthStartDateTime AND ap.MonthEndDateTime
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
        ON sd.OriginalCurrency = ex.CurrencyCode COLLATE DATABASE_DEFAULT
		AND ex.JoinMonth = (CASE WHEN ap.ReportingMonth > @max_available_rate_date THEN @max_available_rate_date ELSE ap.ReportingMonth END ) COLLATE DATABASE_DEFAULT
        WHERE sd.Occurrence_Limit IS NOT NULL

		/*
		SELECT DISTINCT
		 sd.SectionDetailCode, sd.Kalido_TransactionDateTime  --  this is our date field to determine the exchange rate
		, OriginalCurrency
		, Occurrence_Limit
		, Occurrence_ExchangeRate
		, Aggregate_Liability_ExchangeRate
		FROM EDW_Staging.Websure.SectionDetail sd
		WHERE sd.Occurrence_Limit IS NOT NULL
		*/

		--SELECT * FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES WHERE CurrencyCode IN ('GBP', 'EUR') AND JoinMonth LIKE '2018/%'

        --
		--  END CODE BLOCK TO GET EXCHANGE RATES FOR LIMITS
		--

		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].websure.SectionDetail

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	







