-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_update_MaxEndorsement



--4 minute runtime
CREATE PROCEDURE Genius.usp_update_MaxEndorsement
AS /*****************************************************************************
            **   Name:  [dbo].[usp_NoCommas_MaxEndorsement]
            **   Desc:     updates table
            **   Tables:    ##CoverageNoCommas
            **				edw_staging.genius.Policy          
            **				##SectionDetailNoCommas
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **    11/21/2022  Tom Pickrell          Increase column size to varchar(25) for Total_100_Prem_USD, Total_AWAC_Prem_Orig and Total_AWAC_Prem_USD
            **	  09/09/2023  CDA					Increase column size to varchar(25) for GROSS_LIMIT_USD
            **
 ******************************************************************************/
 
    SET NOCOUNT ON;
	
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

    DECLARE @source_key TINYINT;
    SELECT  @source_key = source_key
    FROM    Insight.dbo.sources
    WHERE   source_name = 'genius';

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.##SectionDetailNoCommas') )
            DROP TABLE ##SectionDetailNoCommas;

        SELECT  PolicyCode ,
                SectionCode ,
                SectionDetailCode ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SectionDetailName,
                                                           'Uncoded') ), ',',
                        ' ') AS SectionDetailName ,
                SectionDetailEndorsementNumber ,
                SectionDetailEndorsementStartDate ,
                SectionDetailEndorsementEndDate ,
                ProductCode ,
                LOBCode ,
                PUCCode ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(PLCY_SD_CAPT,
                                                           'Uncoded') ), ',',
                        ' ') AS PLCY_SD_CAPT ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(PLCY_SD_RECUR_FLG,
                                                           'Uncoded') ), ',',
                        ' ') AS PLCY_SD_RECUR_FLG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(PLCY_SD_FLG_5,
                                                           'Uncoded') ), ',',
                        ' ') AS PLCY_SD_FLG_5 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(PLCY_SD_FLG_6,
                                                           'Uncoded') ), ',',
                        ' ') AS PLCY_SD_FLG_6 ,
                PLCY_SD_CONST_CD ,
                PLCY_SD_RSK_LOC_CD ,
                PLCY_SD_AREA_2_CD ,
                PLCY_SD_AREA_3_CD ,
                PLCY_SD_GEO_CLASS_CD ,
                ProductGroup_SectionCode ,
                Kalido_TransactionDateTime ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(CNTNT_VAL, '0') ),
                        ',', ' ') AS CNTNT_VAL ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(CNTNT_VAL_USD, '0') ),
                        ',', ' ') AS CNTNT_VAL_USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(BI_VAL, '0') ), ',',
                        ' ') AS BI_VAL ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(BI_VAL_USD, '0') ),
                        ',', ' ') AS BI_VAL_USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(CAEQ_VAL, '0') ),
                        ',', ' ') AS CAEQ_VAL ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(CAEQ_VAL_USD, '0') ),
                        ',', ' ') AS CAEQ_VAL_USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FL_TX_WIND_VAL, '0') ),
                        ',', ' ') AS FL_TX_WIND_VAL ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FL_TX_WIND_VAL_USD,
                                                           '0') ), ',', ' ') AS FL_TX_WIND_VAL_USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(CA_EQ_FLG,
                                                           'Uncoded') ), ',',
                        ' ') AS CA_EQ_FLG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(EQ_FLG, 'Uncoded') ),
                        ',', ' ') AS EQ_FLG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FLOOD_FLG,
                                                           'Uncoded') ), ',',
                        ' ') AS FLOOD_FLG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(DIC_FLG, 'Uncoded') ),
                        ',', ' ') AS DIC_FLG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(MB_FLG, 'Uncoded') ),
                        ',', ' ') AS MB_FLG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(NET_ONLY_FLG,
                                                           'Uncoded') ), ',',
                        ' ') AS NET_ONLY_FLG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AWAC_PART_LYR, '0') ),
                        ',', ' ') AS AWAC_PART_LYR ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_COMP_NM, '0') ),
                        ',', ' ') AS FF_COMP_NM ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_PLCY_NBR, '0') ),
                        ',', ' ') AS FF_PLCY_NBR ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_EFF_DT,
                                                           '01/01/1900') ),
                        ',', ' ') AS FF_EFF_DT ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_EXP_DT,
                                                           '01/01/1900') ),
                        ',', ' ') AS FF_EXP_DT ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_PER_CLM_AMT, '0') ),
                        ',', ' ') AS FF_PER_CLM_AMT ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_ANN_AGG, '0') ),
                        ',', ' ') AS FF_ANN_AGG ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_PREM, '0') ),
                        ',', ' ') AS FF_PREM ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FF_PLCY_FORM, '0') ),
                        ',', ' ') AS FF_PLCY_FORM ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(DAYS_TIL_PREM_DUE,
                                                           '0') ), ',', ' ') AS DAYS_TIL_PREM_DUE ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(EXT_RPTNG_PRD, '0') ),
                        ',', ' ') AS EXT_RPTNG_PRD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(OriginalCurrency,
                                                           'Uncoded') ), ',',
                        ' ') AS OriginalCurrency ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Liability_Limit,
                                                           '0') ), ',', ' ') AS Aggregate_Liability_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Liability_PartOf,
                                                           '0') ), ',', ' ') AS Aggregate_Liability_PartOf ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Liability_Attach,
                                                           '0') ), ',', ' ') AS Aggregate_Liability_Attach ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Liability_Defense_InOut,
                                                           '0') ), ',', ' ') AS Aggregate_Liability_Defense_InOut ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Earthquake, '0') ),
                        ',', ' ') AS Earthquake ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AGG_Limits_per_Location_Project,
                                                           '0') ), ',', ' ') AS AGG_Limits_per_Location_Project ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AGG_Retention, '0') ),
                        ',', ' ') AS AGG_Retention ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Liability_Descript_01,
                                                           '0') ), ',', ' ') AS Aggregate_Liability_Descript_01 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregare_Liability_Descript_02,
                                                           '0') ), ',', ' ') AS Aggregare_Liability_Descript_02 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Liability_ExchangeRate,
                                                           '0') ), ',', ' ') AS Aggregate_Liability_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AWAC_layer_ALAE,
                                                           '0') ), ',', ' ') AS AWAC_layer_ALAE ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(UL_layer_ALAE, '0') ),
                        ',', ' ') AS UL_layer_ALAE ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SIR_layer_ALAE, '0') ),
                        ',', ' ') AS SIR_layer_ALAE ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_Sublimit, '0') ),
                        ',', ' ') AS AOP_Sublimit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_Aggregate_Limit,
                                                           '0') ), ',', ' ') AS AOP_Aggregate_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_Deductible, '0') ),
                        ',', ' ') AS AOP_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_Deduct_Type,
                                                           'Uncoded') ), ',',
                        ' ') AS AOP_Deduct_Type ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP__ExchangeRate,
                                                           '0') ), ',', ' ') AS AOP__ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_PD, '0') ), ',',
                        ' ') AS AOP_PD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_Zone, 'Uncoded') ),
                        ',', ' ') AS AOP_Zone ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_BI, 'Uncoded') ),
                        ',', ' ') AS AOP_BI ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_PER_ded, '0') ),
                        ',', ' ') AS AOP_PER_ded ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_Min_Deductible,
                                                           '0') ), ',', ' ') AS AOP_Min_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AOP_Max_Deductible,
                                                           '0') ), ',', ' ') AS AOP_Max_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Acct_Values_Orig,
                                                           '0') ), ',', ' ') AS Acct_Values_Orig ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Rate_Change, '0') ),
                        ',', ' ') AS Rate_Change ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(BII_Limit, '0') ),
                        ',', ' ') AS BII_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(BII_ExchangeRate,
                                                           '0') ), ',', ' ') AS BII_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(BII_Min, '0') ),
                        ',', ' ') AS BII_Min ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(BII_Max, '0') ),
                        ',', ' ') AS BII_Max ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Buildings_Limit,
                                                           '0') ), ',', ' ') AS Buildings_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Buildings_Min, '0') ),
                        ',', ' ') AS Buildings_Min ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Buildings_Max, '0') ),
                        ',', ' ') AS Buildings_Max ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Buildings_ExchangeRate,
                                                           '0') ), ',', ' ') AS Buildings_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(CA_EQ_Acct_Values_Orig,
                                                           '0') ), ',', ' ') AS CA_EQ_Acct_Values_Orig ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Reason_I_exposed_AWAC_capital,
                                                           '0') ), ',', ' ') AS Reason_I_exposed_AWAC_capital ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Contents_Limit, '0') ),
                        ',', ' ') AS Contents_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Contents_Min, '0') ),
                        ',', ' ') AS Contents_Min ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Contents_Max, '0') ),
                        ',', ' ') AS Contents_Max ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Contents_ExchangeRate,
                                                           '0') ), ',', ' ') AS Contents_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Loss_Record_5_year,
                                                           '0') ), ',', ' ') AS Loss_Record_5_year ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Pollution_Code, '0') ),
                        ',', ' ') AS Pollution_Code ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Type_of_Count, '0') ),
                        ',', ' ') AS Type_of_Count ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Eff_Rate_Chg, '0') ),
                        ',', ' ') AS Eff_Rate_Chg ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Industry_Class,
                                                           'Uncoded') ), ',',
                        ' ') AS Industry_Class ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Alt_Exp_US,
                                                           'Uncoded') ), ',',
                        ' ') AS Alt_Exp_US ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Alt_Exp_ROW,
                                                           'Uncoded') ), ',',
                        ' ') AS Alt_Exp_ROW ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Layer_Number, '0') ),
                        ',', ' ') AS Layer_Number ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Alt_Exposure_base_units,
                                                           '0') ), ',', ' ') AS Alt_Exposure_base_units ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_Occ_Limit,
                                                           '0') ), ',', ' ') AS Flood_Occ_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_Agg_Limit,
                                                           '0') ), ',', ' ') AS Flood_Agg_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_Deductible,
                                                           '0') ), ',', ' ') AS Flood_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_ExchangeRate,
                                                           '0') ), ',', ' ') AS Flood_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_PD, '0') ),
                        ',', ' ') AS Flood_PD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_Zone,
                                                           'Uncoded') ), ',',
                        ' ') AS Flood_Zone ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_BI, '0') ),
                        ',', ' ') AS Flood_BI ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_PER_ded, '0') ),
                        ',', ' ') AS Flood_PER_ded ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood_Min_Deductible,
                                                           '0') ), ',', ' ') AS Flood_Min_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flooe_Max_Deductible,
                                                           '0') ), ',', ' ') AS Flooe_Max_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FL_TX_Acct_Values_Orig,
                                                           '0') ), ',', ' ') AS FL_TX_Acct_Values_Orig ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AAL, '0') ), ',',
                        ' ') AS AAL ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(FL_TX_ExchangeRate,
                                                           '0') ), ',', ' ') AS FL_TX_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Informational,
                                                           'Uncoded') ), ',',
                        ' ') AS Informational ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Reinstatement_Type,
                                                           'Uncoded') ), ',',
                        ' ') AS Reinstatement_Type ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Reinstatement_Number,
                                                           '0') ), ',', ' ') AS Reinstatement_Number ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Informational_ExchangeRate,
                                                           '0') ), ',', ' ') AS Informational_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_Sublimit,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_Sublimit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_Aggregate_Limit,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_Aggregate_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_Deductible,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_Deduct_Type,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_Deduct_Type ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_PD,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_PD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_Zone,
                                                           'Uncoded') ), ',',
                        ' ') AS Machinery_Breakdown_Zone ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_BI,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_BI ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_PER_ded,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_PER_ded ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_Min_Deductible,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_Min_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_Max_Deductible,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_Max_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Machinery_Breakdown_ExchangeRate,
                                                           '0') ), ',', ' ') AS Machinery_Breakdown_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_Limit,
                                                           '0') ), ',', ' ') AS Occurrence_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_PartOf,
                                                           '0') ), ',', ' ') AS Occurrence_PartOf ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_Attachment,
                                                           '0') ), ',', ' ') AS Occurrence_Attachment ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_ExchangeRate,
                                                           '0') ), ',', ' ') AS Occurrence_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_Defense_InOut,
                                                           '0') ), ',', ' ') AS Occurrence_Defense_InOut ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(OCC_Limits_per_Location_Project,
                                                           '0') ), ',', ' ') AS OCC_Limits_per_Location_Project ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Flood, '0') ), ',',
                        ' ') AS Flood ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(DIC, '0') ), ',',
                        ' ') AS DIC ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Premium_100_PER,
                                                           '0') ), ',', ' ') AS Premium_100_PER ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(MB, '0') ), ',',
                        ' ') AS MB ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(OCC_Retention, '0') ),
                        ',', ' ') AS OCC_Retention ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AWAC_PER, '0') ),
                        ',', ' ') AS AWAC_PER ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(EO_PER, '0') ), ',',
                        ' ') AS EO_PER ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Non_pay_Cancel,
                                                           'Uncoded') ), ',',
                        ' ') AS Non_pay_Cancel ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(DO_PER, '0') ), ',',
                        ' ') AS DO_PER ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Other_PER, '0') ),
                        ',', ' ') AS Other_PER ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_Layer_Number,
                                                           '0') ), ',', ' ') AS Occurrence_Layer_Number ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_Descript_01,
                                                           'Uncoded') ), ',',
                        ' ') AS Occurrence_Descript_01 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Blended_Other_Description,
                                                           'Uncoded') ), ',',
                        ' ') AS Blended_Other_Description ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Coverage, 'Uncoded') ),
                        ',', ' ') AS Coverage ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Occurrence_Descript_02,
                                                           'Uncoded') ), ',',
                        ' ') AS Occurrence_Descript_02 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Other_Coverage,
                                                           'Uncoded') ), ',',
                        ' ') AS Other_Coverage ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Deductible_Limit,
                                                           '0') ), ',', ' ') AS Deductible_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Deductible_Min, '0') ),
                        ',', ' ') AS Deductible_Min ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Deductible_Max, '0') ),
                        ',', ' ') AS Deductible_Max ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Deductible_ExchangeRate,
                                                           '0') ), ',', ' ') AS Deductible_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Property_Damage_Acct_Values_Orig,
                                                           '0') ), ',', ' ') AS Property_Damage_Acct_Values_Orig ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Average_Rates, '0') ),
                        ',', ' ') AS Average_Rates ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Property_Damage_ExchangeRate,
                                                           '0') ), ',', ' ') AS Property_Damage_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Prem_Adjustment_Frequency,
                                                           '0') ), ',', ' ') AS Prem_Adjustment_Frequency ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_Occ_Limit,
                                                           '0') ), ',', ' ') AS Quake_Occ_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_Agg_Limit,
                                                           '0') ), ',', ' ') AS Quake_Agg_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_Deductible,
                                                           '0') ), ',', ' ') AS Quake_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_ExchangeRate,
                                                           '0') ), ',', ' ') AS Quake_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_PD, '0') ),
                        ',', ' ') AS Quake_PD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_Zone,
                                                           'Uncoded') ), ',',
                        ' ') AS Quake_Zone ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_BI, '0') ),
                        ',', ' ') AS Quake_BI ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_PER_ded, '0') ),
                        ',', ' ') AS Quake_PER_ded ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_Min_Deductible,
                                                           '0') ), ',', ' ') AS Quake_Min_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Quake_Max_Deductible,
                                                           '0') ), ',', ' ') AS Quake_Max_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Per_Occurrence_Retention,
                                                           '0') ), ',', ' ') AS Per_Occurrence_Retention ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Retention,
                                                           '0') ), ',', ' ') AS Aggregate_Retention ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Retention_ExchangeRate,
                                                           '0') ), ',', ' ') AS Retention_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Retention_Defense_InOut,
                                                           '0') ), ',', ' ') AS Retention_Defense_InOut ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(RET_Limits_per_Location_Project,
                                                           '0') ), ',', ' ') AS RET_Limits_per_Location_Project ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Reinsurance_Limit,
                                                           '0') ), ',', ' ') AS Reinsurance_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Reinsurance_Deductible,
                                                           '0') ), ',', ' ') AS Reinsurance_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Reinsurance_ExchangeRate,
                                                           '0') ), ',', ' ') AS Reinsurance_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SelfInsuredRetention_Limit,
                                                           '0') ), ',', ' ') AS SelfInsuredRetention_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SIR_Trigger, '0') ),
                        ',', ' ') AS SIR_Trigger ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SIR_ExchangeRate,
                                                           '0') ), ',', ' ') AS SIR_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SIR_Descript_01,
                                                           'Uncoded') ), ',',
                        ' ') AS SIR_Descript_01 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SIR_Descript_02,
                                                           'Uncoded') ), ',',
                        ' ') AS SIR_Descript_02 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Sublimit_Amount,
                                                           '0') ), ',', ' ') AS Aggregate_Sublimit_Amount ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Sublimit_ExchangeRate,
                                                           '0') ), ',', ' ') AS Aggregate_Sublimit_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Sublimit_Part_of,
                                                           '0') ), ',', ' ') AS Aggregate_Sublimit_Part_of ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Sublimit_Attachment,
                                                           '0') ), ',', ' ') AS Aggregate_Sublimit_Attachment ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Aggregate_Sublimit_Defense_InOut,
                                                           '0') ), ',', ' ') AS Aggregate_Sublimit_Defense_InOut ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AGG_SUB_Limits_per_Location_Project,
                                                           '0') ), ',', ' ') AS AGG_SUB_Limits_per_Location_Project ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Non_Terrorism_Premium_100,
                                                           '0') ), ',', ' ') AS Non_Terrorism_Premium_100 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AWAC_non_Terrorism_Premium,
                                                           '0') ), ',', ' ') AS AWAC_non_Terrorism_Premium ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Terr_Prem_100, '0') ),
                        ',', ' ') AS Terr_Prem_100 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Terr_ExchangeRate,
                                                           '0') ), ',', ' ') AS Terr_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AWAC_Terr_Prem, '0') ),
                        ',', ' ') AS AWAC_Terr_Prem ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(TIV, '0') ), ',',
                        ' ') AS TIV ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(TIV_ExchangeRate,
                                                           '0') ), ',', ' ') AS TIV_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Account_Description,
                                                           '0') ), ',', ' ') AS Account_Description ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Total_AWAC_G_Lim,
                                                           '0') ), ',', ' ') AS Total_AWAC_G_Lim ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Total_100_prem, '0') ),
                        ',', ' ') AS Total_100_prem ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Gross_Limit_USD,
                                                           '0') ), ',', ' ') AS Gross_Limit_USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Total_100_Prem_USD,
                                                           '0') ), ',', ' ') AS Total_100_Prem_USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Total_AWAC_Prem_Orig,
                                                           '0') ), ',', ' ') AS Total_AWAC_Prem_Orig ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Total_AWAC_Prem_USD,
                                                           '0') ), ',', ' ') AS Total_AWAC_Prem_USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Total_No_of_layers,
                                                           '0') ), ',', ' ') AS Total_No_of_layers ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AWAC_Per_Total, '0') ),
                        ',', ' ') AS AWAC_Per_Total ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_Occ_Limit, '0') ),
                        ',', ' ') AS Wind_Occ_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_Agg_Limit, '0') ),
                        ',', ' ') AS Wind_Agg_Limit ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_Deductible,
                                                           '0') ), ',', ' ') AS Wind_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_PD, '0') ),
                        ',', ' ') AS Wind_PD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_Zone,
                                                           'Uncoded') ), ',',
                        ' ') AS Wind_Zone ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_BI, '0') ),
                        ',', ' ') AS Wind_BI ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_Per_ded, '0') ),
                        ',', ' ') AS Wind_Per_ded ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_Min_Deductible,
                                                           '0') ), ',', ' ') AS Wind_Min_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_Max_Deductible,
                                                           '0') ), ',', ' ') AS Wind_Max_Deductible ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(Wind_ExchangeRate,
                                                           '0') ), ',', ' ') AS Wind_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(ExtraExpense, '0') ),
                        ',', ' ') AS ExtraExpense ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(ExtraExpense_ExchangeRate,
                                                           '0') ), ',', ' ') AS ExtraExpense_ExchangeRate ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(NYFTZ, '-9999') ),
                        ',', ' ') AS NYFTZ
        INTO    ##SectionDetailNoCommas
        FROM    Genius.SectionDetail



        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.##CoverageNoCommas') )
            DROP TABLE ##CoverageNoCommas;

        SELECT  PolicyCode ,
                SectionCode ,
                SectionDetailCode ,
                CoverageCode ,
                CoverageEndorsementNumber ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(CoverageName,
                                                           'Uncoded') ), ',',
                        ' ') AS CoverageName ,
                CoverageCategory ,
                CoverageType ,
                CoverageEndorsementStartDate ,
                CoverageEndorsementEndDate ,
                Kalido_TransactionDateTime ,
                CoverageOrigCurrency ,
                Deductible1Currency ,
                Deductible2Currency ,
                PremiumRate ,
                Premium ,
                PremiumUSD ,
                ExchangeRate ,
                RatingBasisAmount ,
                LimitAmount ,
                LimitAmountUSD ,
                Deductible1 ,
                Deductible1USD ,
                Deductible2 ,
                Deductible2USD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_FLG_1, '0') ),
                        ',', ' ') AS COV_FLG_1 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_FLG_2, '0') ),
                        ',', ' ') AS COV_FLG_2 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_FLG_3, '0') ),
                        ',', ' ') AS COV_FLG_3 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_NBR_1, '9999') ),
                        ',', ' ') AS COV_NBR_1 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_CD_1,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_EXT_CD_1 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_CD_2,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_EXT_CD_2 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_DT_1,
                                                           '01/01/1900') ),
                        ',', ' ') AS COV_EXT_DT_1 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_DT_2,
                                                           '01/01/1900') ),
                        ',', ' ') AS COV_EXT_DT_2 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_DT_3,
                                                           '01/01/1900') ),
                        ',', ' ') AS COV_EXT_DT_3 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_DT_4,
                                                           '01/01/1900') ),
                        ',', ' ') AS COV_EXT_DT_4 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_NBR_1,
                                                           '9999') ), ',', ' ') AS COV_EXT_NBR_1 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_NBR_2,
                                                           '9999') ), ',', ' ') AS COV_EXT_NBR_2 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_NBR_3,
                                                           '9999') ), ',', ' ') AS COV_EXT_NBR_3 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_NBR_4,
                                                           '9999') ), ',', ' ') AS COV_EXT_NBR_4 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_NBR_5,
                                                           '9999') ), ',', ' ') AS COV_EXT_NBR_5 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_NBR_6,
                                                           '-9999') ), ',',
                        ' ') AS COV_EXT_NBR_6 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_NARTVE,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_NARTVE ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_REF_1,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_EXT_REF_1 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_EXT_REF_2,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_EXT_REF_2 ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_ProductCode,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_ProductCode ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_POLL_CD,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_POLL_CD ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(COV_IND_CLASS,
                                                           'Uncoded') ), ',',
                        ' ') AS COV_IND_CLASS ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(NJ_SURPLUS,
                                                           'Uncoded') ), ',',
                        ' ') AS NJ_SURPLUS ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(AUDITABLE,
                                                           'Uncoded') ), ',',
                        ' ') AS AUDITABLE ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(ADMITTED, 'Uncoded') ),
                        ',', ' ') AS ADMITTED ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(EXEMPT, 'Uncoded') ),
                        ',', ' ') AS EXEMPT ,
                REPLACE(( dbo.udfReplaceNullsSpacesAndTrim(SUB_PROD_COMM_PCT,
                                                           'Uncoded') ), ',',
                        ' ') AS SUB_PROD_COMM_PCT
        INTO    ##CoverageNoCommas
        FROM    Genius.Coverage


--					BEGIN TRANSACTION                                
                                  


-- POLICY
        DECLARE @STG_CBE_Policy_TMP TABLE
            (
              [PolicyCode] [VARCHAR](100) NOT NULL ,
              [PolicyEndorsementNumber] [VARCHAR](10) NOT NULL ,
              PolCode_EndorsNum VARCHAR(150) PRIMARY KEY
            )


        INSERT  INTO @STG_CBE_Policy_TMP
                ( [PolicyCode] ,
                  [PolicyEndorsementNumber] ,
                  PolCode_EndorsNum
                )
                SELECT  PolicyCode ,
                        MAX(PolicyEndorsementNumber)--AS PolicyEndorsementNumber
                        ,
                        [PolicyCode] + MAX(PolicyEndorsementNumber)
                FROM    EDW_Staging.Genius.Policy
                GROUP BY PolicyCode

        DECLARE @STG_CBE_PolicyMax TABLE
            (
              [PolicyCode] [VARCHAR](100) NOT NULL ,
              [PolicyName] [VARCHAR](200) NULL ,
              [PolicyEndorsementNumber] [VARCHAR](10) NOT NULL ,
              [MasterEndorsementStartDate] [VARCHAR](200) NULL ,
              [MasterEndorsementEndDate] [VARCHAR](200) NULL ,
              [Kalido_TransactionDateTime] [VARCHAR](200) NULL ,
              [PolicyReferenceID] [VARCHAR](100) NULL ,
              [PolicyRenewalOf] [VARCHAR](100) NULL ,
              [LastUpdatedDate] [VARCHAR](200) NULL ,
              [AWAC_Percent_Share] [VARCHAR](100) NULL ,
              [Commission_Percent] [VARCHAR](100) NULL ,
              [ReasonCode] [VARCHAR](100) NULL ,
              [CancellationTermsCode] [VARCHAR](200) NULL ,
              [ProductCode] [VARCHAR](20) NULL ,
              [PolicyTermCode] [VARCHAR](200) NULL ,
              [PolicyFormCode] [VARCHAR](20) NULL ,
              [BranchCode] [VARCHAR](200) NULL ,
              [PolicyCoverageTypeCode] [VARCHAR](20) NULL ,
              [InwardOutwardCode] [VARCHAR](200) NULL ,
              [PolicyTypeCode] [VARCHAR](20) NULL ,
              [NewRenewalCode] [VARCHAR](20) NULL ,
              [InstallmentFrequencyCode] [VARCHAR](20) NULL ,
              [PolicyStatusCode] [VARCHAR](20) NULL ,
              [PolicyRecordTypeCode] [VARCHAR](20) NULL ,
              [CountryOfOriginCode] [VARCHAR](200) NULL ,
              [NoOfInstallmentsCode] [VARCHAR](20) NULL ,
              [Employee_UnderwriterCode] [VARCHAR](20) NULL ,
              [Employee_UACode] [VARCHAR](200) NULL ,
              [BrokerContact_BrokerCode] [VARCHAR](200) NULL ,
              [BrokerContact_OrigBrokerCode] [VARCHAR](200) NULL ,
              [Company_BrokerCode] [VARCHAR](200) NULL ,
              [Company_InsuredCode] [VARCHAR](200) NULL ,
              [Company_AssuredCode] [VARCHAR](200) NULL ,
              [Company_ReAssuredCode] [VARCHAR](200) NULL ,
              [Company_RSCBrokerCode] [VARCHAR](200) NULL ,
              [Company_OriginatingBrokerCode] [VARCHAR](200) NULL ,
              [CompanyCaptiveCode] [VARCHAR](200) NULL ,
              [LOBCode] [VARCHAR](200) NULL ,
              [PolicyInceptionDate] [VARCHAR](200) NULL ,
              [PolicyExpiryDate] [VARCHAR](100) NULL ,
              [PolicyWrittenDate] [VARCHAR](100) NULL ,
              [UnderwritingYear] [VARCHAR](10) NULL ,
              [PolicyInternalStatusCode] [VARCHAR](20) NULL ,
              [PLCY_RENEW_BUS_CD] [VARCHAR](20) NULL ,
              [PLCY_ASSMD_DIRECT_CD] [VARCHAR](20) NULL ,
              [DEPT_CD] [VARCHAR](20) NULL ,
              [SKELETON_CD] [VARCHAR](20) NULL ,
              [AUTH_CD] [VARCHAR](20) NULL ,
              [DateRecieved] [VARCHAR](40) NULL ,
              [BoundDate] [VARCHAR](40) NULL ,
              [DateQuoted] [VARCHAR](40) NULL ,
              [PendingLitDate] [VARCHAR](40) NULL ,
              [LineOfBusinessCode] [VARCHAR](40) NULL ,
              [PUCCode] [VARCHAR](40) NULL ,
              [SectionCode] [VARCHAR](40) NULL ,
              [FET_Percent] [VARCHAR](100) NULL ,
              [Other_Percent] [VARCHAR](100) NULL ,
              [Tax_Percent] [VARCHAR](100) NULL ,
              [Comm_Percent] [VARCHAR](100) NULL ,
              [RSC_Comm_Percent] [VARCHAR](100) NULL ,
              [RI_Override_Percent] [VARCHAR](100) NULL ,
              [IPT_Tax_Flat_Amount] [VARCHAR](100) NULL ,
              [HQ_State] [VARCHAR](5) NULL ,
              [HQ_Country] [VARCHAR](5) NULL ,
              [HQ_Region] [VARCHAR](5) NULL ,
              [LossAdjusterCode] [VARCHAR](50) NULL ,
              [AdmittedFlag] [VARCHAR](10) NULL ,
              [ICP] [MONEY] NULL ,
              [ICP_FLAG] [VARCHAR](10) NULL ,
              [USBusType] [VARCHAR](255) NULL ,
              [USBusTypeFlag] [VARCHAR](255) NULL ,
              [CountType] [VARCHAR](50) NULL ,
              [CountAmount] [INT] NULL ,
              [ADRLevel] [VARCHAR](50) NULL ,
              [PGM_RevenuePerPolicy] [DECIMAL](18, 0) NULL ,
              [PGM_PrimaryClass] [VARCHAR](50) NULL ,
              [PGM_SecondaryClass] [VARCHAR](50) NULL ,
              [PolicySource] [VARCHAR](200) NULL ,
              [PolicySubProduct] [VARCHAR](200) NULL ,
              [DRPrimaryExcess] [VARCHAR](200) NULL ,
              [DRPublicFlag] [VARCHAR](200) NULL ,
              [DRReinsuranceOnly] [VARCHAR](200) NULL ,
              [DRSubDefenseIVO] [VARCHAR](200) NULL ,
              [DRSource] [VARCHAR](200) NULL ,
              [DRSubprogram] [VARCHAR](200) NULL ,
              [DRTypeOfOrg] [VARCHAR](200) NULL ,
              [DRTypeOfOrgID] [INT] NULL ,
              [DRSideADIC] [VARCHAR](200) NULL ,
              [DRASPN] [VARCHAR](200) NULL ,
              [DRCoreCraft] [VARCHAR](200) NULL ,
              [DRGoalGroup] [VARCHAR](200) NULL ,
              [DRPlanGroup] [VARCHAR](200) NULL ,
              [DRLineOfBusiness] [VARCHAR](200) NULL ,
              [DRLeadGroup] [VARCHAR](200) NULL ,
              [DRStatusComments] [VARCHAR](200) NULL ,
              [DRSubmissionID] [INT] NULL ,
              [PGM_ProgramManager] [VARCHAR](200) NULL ,
              [AggregateDeductibleFlag] [VARCHAR](10) NULL ,
              [AggregateAmount] [VARCHAR](50) NULL ,
              [MaintenanceDeductible] [VARCHAR](50) NULL ,
              [NumLawyers] [DECIMAL](18, 0) NULL ,
              [RenewalNotMatchExpiry] [VARCHAR](10) NULL ,
              [POL_PK] [INT] IDENTITY(1, 1)
                             PRIMARY KEY
            )
	
	

        INSERT  INTO @STG_CBE_PolicyMax
                ( [PolicyCode] ,
                  [PolicyName] ,
                  [PolicyEndorsementNumber] ,
                  [MasterEndorsementStartDate] ,
                  [MasterEndorsementEndDate] ,
                  [Kalido_TransactionDateTime] ,
                  [PolicyReferenceID] ,
                  [PolicyRenewalOf] ,
                  [LastUpdatedDate] ,
                  [AWAC_Percent_Share] ,
                  [Commission_Percent] ,
                  [ReasonCode] ,
                  [CancellationTermsCode] ,
                  [ProductCode] ,
                  [PolicyTermCode] ,
                  [PolicyFormCode] ,
                  [BranchCode] ,
                  [PolicyCoverageTypeCode] ,
                  [InwardOutwardCode] ,
                  [PolicyTypeCode] ,
                  [NewRenewalCode] ,
                  [InstallmentFrequencyCode] ,
                  [PolicyStatusCode] ,
                  [PolicyRecordTypeCode] ,
                  [CountryOfOriginCode] ,
                  [NoOfInstallmentsCode] ,
                  [Employee_UnderwriterCode] ,
                  [Employee_UACode] ,
                  [BrokerContact_BrokerCode] ,
                  [BrokerContact_OrigBrokerCode] ,
                  [Company_BrokerCode] ,
                  [Company_InsuredCode] ,
                  [Company_AssuredCode] ,
                  [Company_ReAssuredCode] ,
                  [Company_RSCBrokerCode] ,
                  [Company_OriginatingBrokerCode] ,
                  [CompanyCaptiveCode] ,
                  [LOBCode] ,
                  [PolicyInceptionDate] ,
                  [PolicyExpiryDate] ,
                  [PolicyWrittenDate] ,
                  [UnderwritingYear] ,
                  [PolicyInternalStatusCode] ,
                  [PLCY_RENEW_BUS_CD] ,
                  [PLCY_ASSMD_DIRECT_CD] ,
                  [DEPT_CD] ,
                  [SKELETON_CD] ,
                  [AUTH_CD] ,
                  [DateRecieved] ,
                  [BoundDate] ,
                  [DateQuoted] ,
                  [PendingLitDate] ,
                  [LineOfBusinessCode] ,
                  [PUCCode] ,
                  [SectionCode] ,
                  [FET_Percent] ,
                  [Other_Percent] ,
                  [Tax_Percent] ,
                  [Comm_Percent] ,
                  [RSC_Comm_Percent] ,
                  [RI_Override_Percent] ,
                  [IPT_Tax_Flat_Amount] ,
                  [HQ_State] ,
                  [HQ_Country] ,
                  [HQ_Region] ,
                  [LossAdjusterCode] ,
                  [AdmittedFlag] ,
                  [ICP] ,
                  [ICP_FLAG] ,
                  [USBusType] ,
                  [USBusTypeFlag] ,
                  [CountType] ,
                  [CountAmount] ,
                  [ADRLevel] ,
                  [PGM_RevenuePerPolicy] ,
                  [PGM_PrimaryClass] ,
                  [PGM_SecondaryClass] ,
                  [PolicySource] ,
                  [PolicySubProduct] ,
                  [DRPrimaryExcess] ,
                  [DRPublicFlag] ,
                  [DRReinsuranceOnly] ,
                  [DRSubDefenseIVO] ,
                  [DRSource] ,
                  [DRSubprogram] ,
                  [DRTypeOfOrg] ,
                  [DRTypeOfOrgID] ,
                  [DRSideADIC] ,
                  [DRASPN] ,
                  [DRCoreCraft] ,
                  [DRGoalGroup] ,
                  [DRPlanGroup] ,
                  [DRLineOfBusiness] ,
                  [DRLeadGroup] ,
                  [DRStatusComments] ,
                  [DRSubmissionID] ,
                  [PGM_ProgramManager] ,
                  [AggregateDeductibleFlag] ,
                  [AggregateAmount] ,
                  [MaintenanceDeductible] ,
                  [NumLawyers] ,
                  [RenewalNotMatchExpiry]
                )
                SELECT  [PolicyCode] ,
                        [PolicyName] ,
                        [PolicyEndorsementNumber] ,
                        [MasterEndorsementStartDate] ,
                        [MasterEndorsementEndDate] ,
                        [Kalido_TransactionDateTime] ,
                        [PolicyReferenceID] ,
                        [PolicyRenewalOf] ,
                        [LastUpdatedDate] ,
                        [AWAC_Percent_Share] ,
                        [Commission_Percent] ,
                        [ReasonCode] ,
                        [CancellationTermsCode] ,
                        [ProductCode] ,
                        [PolicyTermCode] ,
                        [PolicyFormCode] ,
                        [BranchCode] ,
                        [PolicyCoverageTypeCode] ,
                        [InwardOutwardCode] ,
                        [PolicyTypeCode] ,
                        [NewRenewalCode] ,
                        [InstallmentFrequencyCode] ,
                        [PolicyStatusCode] ,
                        [PolicyRecordTypeCode] ,
                        [CountryOfOriginCode] ,
                        [NoOfInstallmentsCode] ,
                        [Employee_UnderwriterCode] ,
                        [Employee_UACode] ,
                        [BrokerContact_BrokerCode] ,
                        [BrokerContact_OrigBrokerCode] ,
                        [Company_BrokerCode] ,
                        [Company_InsuredCode] ,
                        [Company_AssuredCode] ,
                        [Company_ReAssuredCode] ,
                        [Company_RSCBrokerCode] ,
                        [Company_OriginatingBrokerCode] ,
                        [CompanyCaptiveCode] ,
                        [LOBCode] ,
                        [PolicyInceptionDate] ,
                        [PolicyExpiryDate] ,
                        [PolicyWrittenDate] ,
                        [UnderwritingYear] ,
                        [PolicyInternalStatusCode] ,
                        [PLCY_RENEW_BUS_CD] ,
                        [PLCY_ASSMD_DIRECT_CD] ,
                        [DEPT_CD] ,
                        [SKELETON_CD] ,
                        [AUTH_CD] ,
                        [DateRecieved] ,
                        [BoundDate] ,
                        [DateQuoted] ,
                        [PendingLitDate] ,
                        [LineOfBusinessCode] ,
                        [PUCCode] ,
                        [SectionCode] ,
                        [FET_Percent] ,
                        [Other_Percent] ,
                        [Tax_Percent] ,
                        [Comm_Percent] ,
                        [RSC_Comm_Percent] ,
                        [RI_Override_Percent] ,
                        [IPT_Tax_Flat_Amount] ,
                        [HQ_State] ,
                        [HQ_Country] ,
                        [HQ_Region] ,
                        [LossAdjusterCode] ,
                        [AdmittedFlag] ,
                        [ICP] ,
                        [ICP_FLAG] ,
                        [USBusType] ,
                        [USBusTypeFlag] ,
                        [CountType] ,
                        [CountAmount] ,
                        [ADRLevel] ,
                        [PGM_RevenuePerPolicy] ,
                        [PGM_PrimaryClass] ,
                        [PGM_SecondaryClass] ,
                        [PolicySource] ,
                        [PolicySubProduct] ,
                        [DRPrimaryExcess] ,
                        [DRPublicFlag] ,
                        [DRReinsuranceOnly] ,
                        [DRSubDefenseIVO] ,
                        [DRSource] ,
                        [DRSubprogram] ,
                        [DRTypeOfOrg] ,
                        [DRTypeOfOrgID] ,
                        [DRSideADIC] ,
                        [DRASPN] ,
                        [DRCoreCraft] ,
                        [DRGoalGroup] ,
                        [DRPlanGroup] ,
                        [DRLineOfBusiness] ,
                        [DRLeadGroup] ,
                        [DRStatusComments] ,
                        [DRSubmissionID] ,
                        [PGM_ProgramManager] ,
                        [AggregateDeductibleFlag] ,
                        [AggregateAmount] ,
                        [MaintenanceDeductible] ,
                        [NumLawyers] ,
                        [RenewalNotMatchExpiry]
                FROM    EDW_Staging.Genius.Policy
                WHERE   PolicyCode + PolicyEndorsementNumber IN (
                        SELECT  PolCode_EndorsNum
                        FROM    @STG_CBE_Policy_TMP )
  
  
  
        TRUNCATE TABLE EDW_Staging.Genius.Policy


        INSERT  INTO EDW_Staging.Genius.Policy
                ( [PolicyCode] ,
                  [PolicyName] ,
                  [PolicyEndorsementNumber] ,
                  [MasterEndorsementStartDate] ,
                  [MasterEndorsementEndDate] ,
                  [Kalido_TransactionDateTime] ,
                  [PolicyReferenceID] ,
                  [PolicyRenewalOf] ,
                  [LastUpdatedDate] ,
                  [AWAC_Percent_Share] ,
                  [Commission_Percent] ,
                  [ReasonCode] ,
                  [CancellationTermsCode] ,
                  [ProductCode] ,
                  [PolicyTermCode] ,
                  [PolicyFormCode] ,
                  [BranchCode] ,
                  [PolicyCoverageTypeCode] ,
                  [InwardOutwardCode] ,
                  [PolicyTypeCode] ,
                  [NewRenewalCode] ,
                  [InstallmentFrequencyCode] ,
                  [PolicyStatusCode] ,
                  [PolicyRecordTypeCode] ,
                  [CountryOfOriginCode] ,
                  [NoOfInstallmentsCode] ,
                  [Employee_UnderwriterCode] ,
                  [Employee_UACode] ,
                  [BrokerContact_BrokerCode] ,
                  [BrokerContact_OrigBrokerCode] ,
                  [Company_BrokerCode] ,
                  [Company_InsuredCode] ,
                  [Company_AssuredCode] ,
                  [Company_ReAssuredCode] ,
                  [Company_RSCBrokerCode] ,
                  [Company_OriginatingBrokerCode] ,
                  [CompanyCaptiveCode] ,
                  [LOBCode] ,
                  [PolicyInceptionDate] ,
                  [PolicyExpiryDate] ,
                  [PolicyWrittenDate] ,
                  [UnderwritingYear] ,
                  [PolicyInternalStatusCode] ,
                  [PLCY_RENEW_BUS_CD] ,
                  [PLCY_ASSMD_DIRECT_CD] ,
                  [DEPT_CD] ,
                  [SKELETON_CD] ,
                  [AUTH_CD] ,
                  [DateRecieved] ,
                  [BoundDate] ,
                  [DateQuoted] ,
                  [PendingLitDate] ,
                  [LineOfBusinessCode] ,
                  [PUCCode] ,
                  [SectionCode] ,
                  [FET_Percent] ,
                  [Other_Percent] ,
                  [Tax_Percent] ,
                  [Comm_Percent] ,
                  [RSC_Comm_Percent] ,
                  [RI_Override_Percent] ,
                  [IPT_Tax_Flat_Amount] ,
                  [HQ_State] ,
                  [HQ_Country] ,
                  [HQ_Region] ,
                  [LossAdjusterCode] ,
                  [AdmittedFlag] ,
                  [ICP] ,
                  [ICP_FLAG] ,
                  [USBusType] ,
                  [USBusTypeFlag] ,
                  [CountType] ,
                  [CountAmount] ,
                  [ADRLevel] ,
                  [PGM_RevenuePerPolicy] ,
                  [PGM_PrimaryClass] ,
                  [PGM_SecondaryClass] ,
                  [PolicySource] ,
                  [PolicySubProduct] ,
                  [DRPrimaryExcess] ,
                  [DRPublicFlag] ,
                  [DRReinsuranceOnly] ,
                  [DRSubDefenseIVO] ,
                  [DRSource] ,
                  [DRSubprogram] ,
                  [DRTypeOfOrg] ,
                  [DRTypeOfOrgID] ,
                  [DRSideADIC] ,
                  [DRASPN] ,
                  [DRCoreCraft] ,
                  [DRGoalGroup] ,
                  [DRPlanGroup] ,
                  [DRLineOfBusiness] ,
                  [DRLeadGroup] ,
                  [DRStatusComments] ,
                  [DRSubmissionID] ,
                  [PGM_ProgramManager] ,
                  [AggregateDeductibleFlag] ,
                  [AggregateAmount] ,
                  [MaintenanceDeductible] ,
                  [NumLawyers] ,
                  [RenewalNotMatchExpiry]
                  , source_key
                )
                SELECT  [PolicyCode] ,
                        [PolicyName] ,
                        [PolicyEndorsementNumber] ,
                        [MasterEndorsementStartDate] ,
                        [MasterEndorsementEndDate] ,
                        [Kalido_TransactionDateTime] ,
                        [PolicyReferenceID] ,
                        [PolicyRenewalOf] ,
                        [LastUpdatedDate] ,
                        [AWAC_Percent_Share] ,
                        [Commission_Percent] ,
                        [ReasonCode] ,
                        [CancellationTermsCode] ,
                        [ProductCode] ,
                        [PolicyTermCode] ,
                        [PolicyFormCode] ,
                        [BranchCode] ,
                        [PolicyCoverageTypeCode] ,
                        [InwardOutwardCode] ,
                        [PolicyTypeCode] ,
                        [NewRenewalCode] ,
                        [InstallmentFrequencyCode] ,
                        [PolicyStatusCode] ,
                        [PolicyRecordTypeCode] ,
                        [CountryOfOriginCode] ,
                        [NoOfInstallmentsCode] ,
                        [Employee_UnderwriterCode] ,
                        [Employee_UACode] ,
                        [BrokerContact_BrokerCode] ,
                        [BrokerContact_OrigBrokerCode] ,
                        [Company_BrokerCode] ,
                        [Company_InsuredCode] ,
                        [Company_AssuredCode] ,
                        [Company_ReAssuredCode] ,
                        [Company_RSCBrokerCode] ,
                        [Company_OriginatingBrokerCode] ,
                        [CompanyCaptiveCode] ,
                        [LOBCode] ,
                        [PolicyInceptionDate] ,
                        [PolicyExpiryDate] ,
                        [PolicyWrittenDate] ,
                        [UnderwritingYear] ,
                        [PolicyInternalStatusCode] ,
                        [PLCY_RENEW_BUS_CD] ,
                        [PLCY_ASSMD_DIRECT_CD] ,
                        [DEPT_CD] ,
                        [SKELETON_CD] ,
                        [AUTH_CD] ,
                        [DateRecieved] ,
                        [BoundDate] ,
                        [DateQuoted] ,
                        [PendingLitDate] ,
                        [LineOfBusinessCode] ,
                        [PUCCode] ,
                        [SectionCode] ,
                        [FET_Percent] ,
                        [Other_Percent] ,
                        [Tax_Percent] ,
                        [Comm_Percent] ,
                        [RSC_Comm_Percent] ,
                        [RI_Override_Percent] ,
                        [IPT_Tax_Flat_Amount] ,
                        [HQ_State] ,
                        [HQ_Country] ,
                        [HQ_Region] ,
                        [LossAdjusterCode] ,
                        [AdmittedFlag] ,
                        [ICP] ,
                        [ICP_FLAG] ,
                        [USBusType] ,
                        [USBusTypeFlag] ,
                        [CountType] ,
                        [CountAmount] ,
                        [ADRLevel] ,
                        [PGM_RevenuePerPolicy] ,
                        [PGM_PrimaryClass] ,
                        [PGM_SecondaryClass] ,
                        [PolicySource] ,
                        [PolicySubProduct] ,
                        [DRPrimaryExcess] ,
                        [DRPublicFlag] ,
                        [DRReinsuranceOnly] ,
                        [DRSubDefenseIVO] ,
                        [DRSource] ,
                        [DRSubprogram] ,
                        [DRTypeOfOrg] ,
                        [DRTypeOfOrgID] ,
                        [DRSideADIC] ,
                        [DRASPN] ,
                        [DRCoreCraft] ,
                        [DRGoalGroup] ,
                        [DRPlanGroup] ,
                        [DRLineOfBusiness] ,
                        [DRLeadGroup] ,
                        [DRStatusComments] ,
                        [DRSubmissionID] ,
                        [PGM_ProgramManager] ,
                        [AggregateDeductibleFlag] ,
                        [AggregateAmount] ,
                        [MaintenanceDeductible] ,
                        [NumLawyers] ,
                        [RenewalNotMatchExpiry]
                        , @source_key AS source_key
                FROM    @STG_CBE_PolicyMax





-- SECTION DETAIL

        DECLARE @STG_CBE_SECTIONDETAIL_NOCOMMAS_TMP TABLE
            (
              [SectionDetailCode] [VARCHAR](200) NOT NULL ,
              [SectionDetailEndorsementNumber] [VARCHAR](20) NOT NULL ,
              [SecCode_EndorsNum] VARCHAR(255) PRIMARY KEY
            )


        INSERT  INTO @STG_CBE_SECTIONDETAIL_NOCOMMAS_TMP
                ( [SectionDetailCode] ,
                  [SectionDetailEndorsementNumber] ,
                  [SecCode_EndorsNum]
                )
                SELECT  SectionDetailCode ,
                        MAX(SectionDetailEndorsementNumber) --AS SectionDetailEndorsementNumber
                        ,
                        SectionDetailCode + MAX(SectionDetailEndorsementNumber)
                FROM    ##SectionDetailNoCommas
                GROUP BY SectionDetailCode


        DECLARE @STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX TABLE
            (
              [PolicyCode] [VARCHAR](100) NULL ,
              [SectionCode] [VARCHAR](100) NULL ,
              [SectionDetailCode] [VARCHAR](200) NOT NULL ,
              [SectionDetailName] [VARCHAR](200) NULL ,
              [SectionDetailEndorsementNumber] [VARCHAR](20) NOT NULL ,
              [SectionDetailEndorsementStartDate] [VARCHAR](100) NULL ,
              [SectionDetailEndorsementEndDate] [VARCHAR](100) NULL ,
              [ProductCode] [VARCHAR](20) NULL ,
              [LOBCode] [VARCHAR](50) NULL ,
              [PUCCode] [VARCHAR](50) NULL ,
              [PLCY_SD_CAPT] [VARCHAR](70) NULL ,
              [PLCY_SD_RECUR_FLG] [VARCHAR](20) NULL ,
              [PLCY_SD_FLG_5] [VARCHAR](20) NULL ,
              [PLCY_SD_FLG_6] [VARCHAR](20) NULL ,
              [PLCY_SD_CONST_CD] [VARCHAR](20) NULL ,
              [PLCY_SD_RSK_LOC_CD] [VARCHAR](20) NULL ,
              [PLCY_SD_AREA_2_CD] [VARCHAR](20) NULL ,
              [PLCY_SD_AREA_3_CD] [VARCHAR](20) NULL ,
              [PLCY_SD_GEO_CLASS_CD] [VARCHAR](20) NULL ,
              [ProductGroup_SectionCode] [VARCHAR](100) NULL ,
              [Kalido_TransactionDateTime] [VARCHAR](200) NULL ,
              [CNTNT_VAL] [VARCHAR](20) NULL ,
              [CNTNT_VAL_USD] [VARCHAR](20) NULL ,
              [BI_VAL] [VARCHAR](20) NULL ,
              [BI_VAL_USD] [VARCHAR](20) NULL ,
              [CAEQ_VAL] [VARCHAR](20) NULL ,
              [CAEQ_VAL_USD] [VARCHAR](20) NULL ,
              [FL_TX_WIND_VAL] [VARCHAR](20) NULL ,
              [FL_TX_WIND_VAL_USD] [VARCHAR](20) NULL ,
              [CA_EQ_FLG] [VARCHAR](10) NULL ,
              [EQ_FLG] [VARCHAR](10) NULL ,
              [FLOOD_FLG] [VARCHAR](10) NULL ,
              [DIC_FLG] [VARCHAR](10) NULL ,
              [MB_FLG] [VARCHAR](10) NULL ,
              [NET_ONLY_FLG] [VARCHAR](10) NULL ,
              [AWAC_PART_LYR] [VARCHAR](20) NULL ,
              [FF_COMP_NM] [VARCHAR](20) NULL ,
              [FF_PLCY_NBR] [VARCHAR](20) NULL ,
              [FF_EFF_DT] [VARCHAR](20) NULL ,
              [FF_EXP_DT] [VARCHAR](20) NULL ,
              [FF_PER_CLM_AMT] [VARCHAR](20) NULL ,
              [FF_ANN_AGG] [VARCHAR](20) NULL ,
              [FF_PREM] [VARCHAR](20) NULL ,
              [FF_PLCY_FORM] [VARCHAR](20) NULL ,
              [DAYS_TIL_PREM_DUE] [VARCHAR](20) NULL ,
              [EXT_RPTNG_PRD] [VARCHAR](20) NULL ,
              [OriginalCurrency] [VARCHAR](20) NULL ,
              [Aggregate_Liability_Limit] [VARCHAR](20) NULL ,
              [Aggregate_Liability_PartOf] [VARCHAR](20) NULL ,
              [Aggregate_Liability_Attach] [VARCHAR](20) NULL ,
              [Aggregate_Liability_Defense_InOut] [VARCHAR](20) NULL ,
              [Earthquake] [VARCHAR](30) NULL ,
              [AGG_Limits_per_Location_Project] [VARCHAR](30) NULL ,
              [AGG_Retention] [VARCHAR](30) NULL ,
              [Aggregate_Liability_Descript_01] [VARCHAR](30) NULL ,
              [Aggregare_Liability_Descript_02] [VARCHAR](30) NULL ,
              [Aggregate_Liability_ExchangeRate] [VARCHAR](20) NULL ,
              [AWAC_layer_ALAE] [VARCHAR](20) NULL ,
              [UL_layer_ALAE] [VARCHAR](20) NULL ,
              [SIR_layer_ALAE] [VARCHAR](20) NULL ,
              [AOP_Sublimit] [VARCHAR](20) NULL ,
              [AOP_Aggregate_Limit] [VARCHAR](20) NULL ,
              [AOP_Deductible] [VARCHAR](20) NULL ,
              [AOP_Deduct_Type] [VARCHAR](20) NULL ,
              [AOP__ExchangeRate] [VARCHAR](20) NULL ,
              [AOP_PD] [VARCHAR](20) NULL ,
              [AOP_Zone] [VARCHAR](20) NULL ,
              [AOP_BI] [VARCHAR](20) NULL ,
              [AOP_PER_ded] [VARCHAR](30) NULL ,
              [AOP_Min_Deductible] [VARCHAR](30) NULL ,
              [AOP_Max_Deductible] [VARCHAR](30) NULL ,
              [Acct_Values_Orig] [VARCHAR](20) NULL ,
              [Rate_Change] [VARCHAR](500) NULL ,
              [BII_Limit] [VARCHAR](20) NULL ,
              [BII_ExchangeRate] [VARCHAR](20) NULL ,
              [BII_Min] [VARCHAR](20) NULL ,
              [BII_Max] [VARCHAR](20) NULL ,
              [Buildings_Limit] [VARCHAR](20) NULL ,
              [Buildings_Min] [VARCHAR](20) NULL ,
              [Buildings_Max] [VARCHAR](20) NULL ,
              [Buildings_ExchangeRate] [VARCHAR](20) NULL ,
              [CA_EQ_Acct_Values_Orig] [VARCHAR](20) NULL ,
              [Reason_I_exposed_AWAC_capital] [VARCHAR](200) NULL ,
              [Contents_Limit] [VARCHAR](20) NULL ,
              [Contents_Min] [VARCHAR](20) NULL ,
              [Contents_Max] [VARCHAR](20) NULL ,
              [Contents_ExchangeRate] [VARCHAR](20) NULL ,
              [Loss_Record_5_year] [VARCHAR](200) NULL ,
              [Pollution_Code] [VARCHAR](50) NULL ,
              [Type_of_Count] [VARCHAR](20) NULL ,
              [Eff_Rate_Chg] [VARCHAR](20) NULL ,
              [Industry_Class] [VARCHAR](50) NULL ,
              [Alt_Exp_US] [VARCHAR](50) NULL ,
              [Alt_Exp_ROW] [VARCHAR](50) NULL ,
              [Layer_Number] [VARCHAR](20) NULL ,
              [Alt_Exposure_base_units] [VARCHAR](20) NULL ,
              [Flood_Occ_Limit] [VARCHAR](20) NULL ,
              [Flood_Agg_Limit] [VARCHAR](20) NULL ,
              [Flood_Deductible] [VARCHAR](20) NULL ,
              [Flood_ExchangeRate] [VARCHAR](20) NULL ,
              [Flood_PD] [VARCHAR](20) NULL ,
              [Flood_Zone] [VARCHAR](20) NULL ,
              [Flood_BI] [VARCHAR](20) NULL ,
              [Flood_PER_ded] [VARCHAR](30) NULL ,
              [Flood_Min_Deductible] [VARCHAR](30) NULL ,
              [Flooe_Max_Deductible] [VARCHAR](30) NULL ,
              [FL_TX_Acct_Values_Orig] [VARCHAR](20) NULL ,
              [AAL] [VARCHAR](400) NULL ,
              [FL_TX_ExchangeRate] [VARCHAR](20) NULL ,
              [Informational] [VARCHAR](20) NULL ,
              [Reinstatement_Type] [VARCHAR](20) NULL ,
              [Reinstatement_Number] [VARCHAR](20) NULL ,
              [Informational_ExchangeRate] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_Sublimit] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_Aggregate_Limit] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_Deductible] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_Deduct_Type] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_PD] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_Zone] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_BI] [VARCHAR](20) NULL ,
              [Machinery_Breakdown_PER_ded] [VARCHAR](30) NULL ,
              [Machinery_Breakdown_Min_Deductible] [VARCHAR](30) NULL ,
              [Machinery_Breakdown_Max_Deductible] [VARCHAR](30) NULL ,
              [Machinery_Breakdown_ExchangeRate] [VARCHAR](20) NULL ,
              [Occurrence_Limit] [VARCHAR](20) NULL ,
              [Occurrence_PartOf] [VARCHAR](20) NULL ,
              [Occurrence_Attachment] [VARCHAR](20) NULL ,
              [Occurrence_ExchangeRate] [VARCHAR](20) NULL ,
              [Occurrence_Defense_InOut] [VARCHAR](20) NULL ,
              [OCC_Limits_per_Location_Project] [VARCHAR](20) NULL ,
              [Flood] [VARCHAR](20) NULL ,
              [DIC] [VARCHAR](20) NULL ,
              [Premium_100_PER] [VARCHAR](20) NULL ,
              [MB] [VARCHAR](20) NULL ,
              [OCC_Retention] [VARCHAR](20) NULL ,
              [AWAC_PER] [VARCHAR](20) NULL ,
              [EO_PER] [VARCHAR](20) NULL ,
              [Non_pay_Cancel] [VARCHAR](20) NULL ,
              [DO_PER] [VARCHAR](20) NULL ,
              [Other_PER] [VARCHAR](20) NULL ,
              [Occurrence_Layer_Number] [VARCHAR](20) NULL ,
              [Occurrence_Descript_01] [VARCHAR](20) NULL ,
              [Blended_Other_Description] [VARCHAR](20) NULL ,
              [Coverage] [VARCHAR](20) NULL ,
              [Occurrence_Descript_02] [VARCHAR](20) NULL ,
              [Other_Coverage] [VARCHAR](20) NULL ,
              [Deductible_Limit] [VARCHAR](20) NULL ,
              [Deductible_Min] [VARCHAR](20) NULL ,
              [Deductible_Max] [VARCHAR](20) NULL ,
              [Deductible_ExchangeRate] [VARCHAR](20) NULL ,
              [Property_Damage_Acct_Values_Orig] [VARCHAR](20) NULL ,
              [Average_Rates] [VARCHAR](200) NULL ,
              [Property_Damage_ExchangeRate] [VARCHAR](20) NULL ,
              [Prem_Adjustment_Frequency] [VARCHAR](20) NULL ,
              [Quake_Occ_Limit] [VARCHAR](20) NULL ,
              [Quake_Agg_Limit] [VARCHAR](20) NULL ,
              [Quake_Deductible] [VARCHAR](20) NULL ,
              [Quake_ExchangeRate] [VARCHAR](20) NULL ,
              [Quake_PD] [VARCHAR](20) NULL ,
              [Quake_Zone] [VARCHAR](20) NULL ,
              [Quake_BI] [VARCHAR](20) NULL ,
              [Quake_PER_ded] [VARCHAR](30) NULL ,
              [Quake_Min_Deductible] [VARCHAR](30) NULL ,
              [Quake_Max_Deductible] [VARCHAR](30) NULL ,
              [Per_Occurrence_Retention] [VARCHAR](20) NULL ,
              [Aggregate_Retention] [VARCHAR](20) NULL ,
              [Retention_ExchangeRate] [VARCHAR](20) NULL ,
              [Retention_Defense_InOut] [VARCHAR](20) NULL ,
              [RET_Limits_per_Location_Project] [VARCHAR](20) NULL ,
              [Reinsurance_Limit] [VARCHAR](20) NULL ,
              [Reinsurance_Deductible] [VARCHAR](20) NULL ,
              [Reinsurance_ExchangeRate] [VARCHAR](20) NULL ,
              [SelfInsuredRetention_Limit] [VARCHAR](20) NULL ,
              [SIR_Trigger] [VARCHAR](20) NULL ,
              [SIR_ExchangeRate] [VARCHAR](20) NULL ,
              [SIR_Descript_01] [VARCHAR](20) NULL ,
              [SIR_Descript_02] [VARCHAR](20) NULL ,
              [Aggregate_Sublimit_Amount] [VARCHAR](20) NULL ,
              [Aggregate_Sublimit_ExchangeRate] [VARCHAR](20) NULL ,
              [Aggregate_Sublimit_Part_of] [VARCHAR](20) NULL ,
              [Aggregate_Sublimit_Attachment] [VARCHAR](20) NULL ,
              [Aggregate_Sublimit_Defense_InOut] [VARCHAR](20) NULL ,
              [AGG_SUB_Limits_per_Location_Project] [VARCHAR](20) NULL ,
              [Non_Terrorism_Premium_100] [VARCHAR](20) NULL ,
              [AWAC_non_Terrorism_Premium] [VARCHAR](20) NULL ,
              [Terr_Prem_100] [VARCHAR](20) NULL ,
              [Terr_ExchangeRate] [VARCHAR](20) NULL ,
              [AWAC_Terr_Prem] [VARCHAR](20) NULL ,
              [TIV] [VARCHAR](20) NULL ,
              [TIV_ExchangeRate] [VARCHAR](20) NULL ,
              [Account_Description] [VARCHAR](500) NULL ,
              [Total_AWAC_G_Lim] [VARCHAR](20) NULL ,
              [Total_100_prem] [VARCHAR](20) NULL ,
              [Gross_Limit_USD] [VARCHAR](25) NULL ,
              [Total_100_Prem_USD] [VARCHAR](25) NULL ,
              [Total_AWAC_Prem_Orig] [VARCHAR](25) NULL ,
              [Total_AWAC_Prem_USD] [VARCHAR](25) NULL ,
              [Total_No_of_layers] [VARCHAR](20) NULL ,
              [AWAC_Per_Total] [VARCHAR](20) NULL ,
              [Wind_Occ_Limit] [VARCHAR](20) NULL ,
              [Wind_Agg_Limit] [VARCHAR](20) NULL ,
              [Wind_Deductible] [VARCHAR](20) NULL ,
              [Wind_PD] [VARCHAR](20) NULL ,
              [Wind_Zone] [VARCHAR](20) NULL ,
              [Wind_BI] [VARCHAR](20) NULL ,
              [Wind_Per_ded] [VARCHAR](30) NULL ,
              [Wind_Min_Deductible] [VARCHAR](30) NULL ,
              [Wind_Max_Deductible] [VARCHAR](30) NULL ,
              [Wind_ExchangeRate] [VARCHAR](20) NULL ,
              [ExtraExpense] [VARCHAR](20) NULL ,
              [ExtraExpense_ExchangeRate] [VARCHAR](20) NULL ,
              [NYFTZ] [VARCHAR](20) NULL ,
              [SEC_PK_ID] INT IDENTITY(1, 1)
                              PRIMARY KEY
            )
	
        INSERT  INTO @STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX
                ( [PolicyCode] ,
                  [SectionCode] ,
                  [SectionDetailCode] ,
                  [SectionDetailName] ,
                  [SectionDetailEndorsementNumber] ,
                  [SectionDetailEndorsementStartDate] ,
                  [SectionDetailEndorsementEndDate] ,
                  [ProductCode] ,
                  [LOBCode] ,
                  [PUCCode] ,
                  [PLCY_SD_CAPT] ,
                  [PLCY_SD_RECUR_FLG] ,
                  [PLCY_SD_FLG_5] ,
                  [PLCY_SD_FLG_6] ,
                  [PLCY_SD_CONST_CD] ,
                  [PLCY_SD_RSK_LOC_CD] ,
                  [PLCY_SD_AREA_2_CD] ,
                  [PLCY_SD_AREA_3_CD] ,
                  [PLCY_SD_GEO_CLASS_CD] ,
                  [ProductGroup_SectionCode] ,
                  [Kalido_TransactionDateTime] ,
                  [CNTNT_VAL] ,
                  [CNTNT_VAL_USD] ,
                  [BI_VAL] ,
                  [BI_VAL_USD] ,
                  [CAEQ_VAL] ,
                  [CAEQ_VAL_USD] ,
                  [FL_TX_WIND_VAL] ,
                  [FL_TX_WIND_VAL_USD] ,
                  [CA_EQ_FLG] ,
                  [EQ_FLG] ,
                  [FLOOD_FLG] ,
                  [DIC_FLG] ,
                  [MB_FLG] ,
                  [NET_ONLY_FLG] ,
                  [AWAC_PART_LYR] ,
                  [FF_COMP_NM] ,
                  [FF_PLCY_NBR] ,
                  [FF_EFF_DT] ,
                  [FF_EXP_DT] ,
                  [FF_PER_CLM_AMT] ,
                  [FF_ANN_AGG] ,
                  [FF_PREM] ,
                  [FF_PLCY_FORM] ,
                  [DAYS_TIL_PREM_DUE] ,
                  [EXT_RPTNG_PRD] ,
                  [OriginalCurrency] ,
                  [Aggregate_Liability_Limit] ,
                  [Aggregate_Liability_PartOf] ,
                  [Aggregate_Liability_Attach] ,
                  [Aggregate_Liability_Defense_InOut] ,
                  [Earthquake] ,
                  [AGG_Limits_per_Location_Project] ,
                  [AGG_Retention] ,
                  [Aggregate_Liability_Descript_01] ,
                  [Aggregare_Liability_Descript_02] ,
                  [Aggregate_Liability_ExchangeRate] ,
                  [AWAC_layer_ALAE] ,
                  [UL_layer_ALAE] ,
                  [SIR_layer_ALAE] ,
                  [AOP_Sublimit] ,
                  [AOP_Aggregate_Limit] ,
                  [AOP_Deductible] ,
                  [AOP_Deduct_Type] ,
                  [AOP__ExchangeRate] ,
                  [AOP_PD] ,
                  [AOP_Zone] ,
                  [AOP_BI] ,
                  [AOP_PER_ded] ,
                  [AOP_Min_Deductible] ,
                  [AOP_Max_Deductible] ,
                  [Acct_Values_Orig] ,
                  [Rate_Change] ,
                  [BII_Limit] ,
                  [BII_ExchangeRate] ,
                  [BII_Min] ,
                  [BII_Max] ,
                  [Buildings_Limit] ,
                  [Buildings_Min] ,
                  [Buildings_Max] ,
                  [Buildings_ExchangeRate] ,
                  [CA_EQ_Acct_Values_Orig] ,
                  [Reason_I_exposed_AWAC_capital] ,
                  [Contents_Limit] ,
                  [Contents_Min] ,
                  [Contents_Max] ,
                  [Contents_ExchangeRate] ,
                  [Loss_Record_5_year] ,
                  [Pollution_Code] ,
                  [Type_of_Count] ,
                  [Eff_Rate_Chg] ,
                  [Industry_Class] ,
                  [Alt_Exp_US] ,
                  [Alt_Exp_ROW] ,
                  [Layer_Number] ,
                  [Alt_Exposure_base_units] ,
                  [Flood_Occ_Limit] ,
                  [Flood_Agg_Limit] ,
                  [Flood_Deductible] ,
                  [Flood_ExchangeRate] ,
                  [Flood_PD] ,
                  [Flood_Zone] ,
                  [Flood_BI] ,
                  [Flood_PER_ded] ,
                  [Flood_Min_Deductible] ,
                  [Flooe_Max_Deductible] ,
                  [FL_TX_Acct_Values_Orig] ,
                  [AAL] ,
                  [FL_TX_ExchangeRate] ,
                  [Informational] ,
                  [Reinstatement_Type] ,
                  [Reinstatement_Number] ,
                  [Informational_ExchangeRate] ,
                  [Machinery_Breakdown_Sublimit] ,
                  [Machinery_Breakdown_Aggregate_Limit] ,
                  [Machinery_Breakdown_Deductible] ,
                  [Machinery_Breakdown_Deduct_Type] ,
                  [Machinery_Breakdown_PD] ,
                  [Machinery_Breakdown_Zone] ,
                  [Machinery_Breakdown_BI] ,
                  [Machinery_Breakdown_PER_ded] ,
                  [Machinery_Breakdown_Min_Deductible] ,
                  [Machinery_Breakdown_Max_Deductible] ,
                  [Machinery_Breakdown_ExchangeRate] ,
                  [Occurrence_Limit] ,
                  [Occurrence_PartOf] ,
                  [Occurrence_Attachment] ,
                  [Occurrence_ExchangeRate] ,
                  [Occurrence_Defense_InOut] ,
                  [OCC_Limits_per_Location_Project] ,
                  [Flood] ,
                  [DIC] ,
                  [Premium_100_PER] ,
                  [MB] ,
                  [OCC_Retention] ,
                  [AWAC_PER] ,
                  [EO_PER] ,
                  [Non_pay_Cancel] ,
                  [DO_PER] ,
                  [Other_PER] ,
                  [Occurrence_Layer_Number] ,
                  [Occurrence_Descript_01] ,
                  [Blended_Other_Description] ,
                  [Coverage] ,
                  [Occurrence_Descript_02] ,
                  [Other_Coverage] ,
                  [Deductible_Limit] ,
                  [Deductible_Min] ,
                  [Deductible_Max] ,
                  [Deductible_ExchangeRate] ,
                  [Property_Damage_Acct_Values_Orig] ,
                  [Average_Rates] ,
                  [Property_Damage_ExchangeRate] ,
                  [Prem_Adjustment_Frequency] ,
                  [Quake_Occ_Limit] ,
                  [Quake_Agg_Limit] ,
                  [Quake_Deductible] ,
                  [Quake_ExchangeRate] ,
                  [Quake_PD] ,
                  [Quake_Zone] ,
                  [Quake_BI] ,
                  [Quake_PER_ded] ,
                  [Quake_Min_Deductible] ,
                  [Quake_Max_Deductible] ,
                  [Per_Occurrence_Retention] ,
                  [Aggregate_Retention] ,
                  [Retention_ExchangeRate] ,
                  [Retention_Defense_InOut] ,
                  [RET_Limits_per_Location_Project] ,
                  [Reinsurance_Limit] ,
                  [Reinsurance_Deductible] ,
                  [Reinsurance_ExchangeRate] ,
                  [SelfInsuredRetention_Limit] ,
                  [SIR_Trigger] ,
                  [SIR_ExchangeRate] ,
                  [SIR_Descript_01] ,
                  [SIR_Descript_02] ,
                  [Aggregate_Sublimit_Amount] ,
                  [Aggregate_Sublimit_ExchangeRate] ,
                  [Aggregate_Sublimit_Part_of] ,
                  [Aggregate_Sublimit_Attachment] ,
                  [Aggregate_Sublimit_Defense_InOut] ,
                  [AGG_SUB_Limits_per_Location_Project] ,
                  [Non_Terrorism_Premium_100] ,
                  [AWAC_non_Terrorism_Premium] ,
                  [Terr_Prem_100] ,
                  [Terr_ExchangeRate] ,
                  [AWAC_Terr_Prem] ,
                  [TIV] ,
                  [TIV_ExchangeRate] ,
                  [Account_Description] ,
                  [Total_AWAC_G_Lim] ,
                  [Total_100_prem] ,
                  [Gross_Limit_USD] ,
                  [Total_100_Prem_USD] ,
                  [Total_AWAC_Prem_Orig] ,
                  [Total_AWAC_Prem_USD] ,
                  [Total_No_of_layers] ,
                  [AWAC_Per_Total] ,
                  [Wind_Occ_Limit] ,
                  [Wind_Agg_Limit] ,
                  [Wind_Deductible] ,
                  [Wind_PD] ,
                  [Wind_Zone] ,
                  [Wind_BI] ,
                  [Wind_Per_ded] ,
                  [Wind_Min_Deductible] ,
                  [Wind_Max_Deductible] ,
                  [Wind_ExchangeRate] ,
                  [ExtraExpense] ,
                  [ExtraExpense_ExchangeRate] ,
                  [NYFTZ]
                )
                SELECT  [PolicyCode] ,
                        [SectionCode] ,
                        [SectionDetailCode] ,
                        [SectionDetailName] ,
                        [SectionDetailEndorsementNumber] ,
                        [SectionDetailEndorsementStartDate] ,
                        [SectionDetailEndorsementEndDate] ,
                        [ProductCode] ,
                        [LOBCode] ,
                        [PUCCode] ,
                        [PLCY_SD_CAPT] ,
                        [PLCY_SD_RECUR_FLG] ,
                        [PLCY_SD_FLG_5] ,
                        [PLCY_SD_FLG_6] ,
                        [PLCY_SD_CONST_CD] ,
                        [PLCY_SD_RSK_LOC_CD] ,
                        [PLCY_SD_AREA_2_CD] ,
                        [PLCY_SD_AREA_3_CD] ,
                        [PLCY_SD_GEO_CLASS_CD] ,
                        [ProductGroup_SectionCode] ,
                        [Kalido_TransactionDateTime] ,
                        [CNTNT_VAL] ,
                        [CNTNT_VAL_USD] ,
                        [BI_VAL] ,
                        [BI_VAL_USD] ,
                        [CAEQ_VAL] ,
                        [CAEQ_VAL_USD] ,
                        [FL_TX_WIND_VAL] ,
                        [FL_TX_WIND_VAL_USD] ,
                        [CA_EQ_FLG] ,
                        [EQ_FLG] ,
                        [FLOOD_FLG] ,
                        [DIC_FLG] ,
                        [MB_FLG] ,
                        [NET_ONLY_FLG] ,
                        [AWAC_PART_LYR] ,
                        [FF_COMP_NM] ,
                        [FF_PLCY_NBR] ,
                        [FF_EFF_DT] ,
                        [FF_EXP_DT] ,
                        [FF_PER_CLM_AMT] ,
                        [FF_ANN_AGG] ,
                        [FF_PREM] ,
                        [FF_PLCY_FORM] ,
                        [DAYS_TIL_PREM_DUE] ,
                        [EXT_RPTNG_PRD] ,
                        [OriginalCurrency] ,
                        [Aggregate_Liability_Limit] ,
                        [Aggregate_Liability_PartOf] ,
                        [Aggregate_Liability_Attach] ,
                        [Aggregate_Liability_Defense_InOut] ,
                        [Earthquake] ,
                        [AGG_Limits_per_Location_Project] ,
                        [AGG_Retention] ,
                        [Aggregate_Liability_Descript_01] ,
                        [Aggregare_Liability_Descript_02] ,
                        [Aggregate_Liability_ExchangeRate] ,
                        [AWAC_layer_ALAE] ,
                        [UL_layer_ALAE] ,
                        [SIR_layer_ALAE] ,
                        [AOP_Sublimit] ,
                        [AOP_Aggregate_Limit] ,
                        [AOP_Deductible] ,
                        [AOP_Deduct_Type] ,
                        [AOP__ExchangeRate] ,
                        [AOP_PD] ,
                        [AOP_Zone] ,
                        [AOP_BI] ,
                        [AOP_PER_ded] ,
                        [AOP_Min_Deductible] ,
                        [AOP_Max_Deductible] ,
                        [Acct_Values_Orig] ,
                        [Rate_Change] ,
                        [BII_Limit] ,
                        [BII_ExchangeRate] ,
                        [BII_Min] ,
                        [BII_Max] ,
                        [Buildings_Limit] ,
                        [Buildings_Min] ,
                        [Buildings_Max] ,
                        [Buildings_ExchangeRate] ,
                        [CA_EQ_Acct_Values_Orig] ,
                        [Reason_I_exposed_AWAC_capital] ,
                        [Contents_Limit] ,
                        [Contents_Min] ,
                        [Contents_Max] ,
                        [Contents_ExchangeRate] ,
                        [Loss_Record_5_year] ,
                        [Pollution_Code] ,
                        [Type_of_Count] ,
                        [Eff_Rate_Chg] ,
                        [Industry_Class] ,
                        [Alt_Exp_US] ,
                        [Alt_Exp_ROW] ,
                        [Layer_Number] ,
                        [Alt_Exposure_base_units] ,
                        [Flood_Occ_Limit] ,
                        [Flood_Agg_Limit] ,
                        [Flood_Deductible] ,
                        [Flood_ExchangeRate] ,
                        [Flood_PD] ,
                        [Flood_Zone] ,
                        [Flood_BI] ,
                        [Flood_PER_ded] ,
                        [Flood_Min_Deductible] ,
                        [Flooe_Max_Deductible] ,
                        [FL_TX_Acct_Values_Orig] ,
                        [AAL] ,
                        [FL_TX_ExchangeRate] ,
                        [Informational] ,
                        [Reinstatement_Type] ,
                        [Reinstatement_Number] ,
                        [Informational_ExchangeRate] ,
                        [Machinery_Breakdown_Sublimit] ,
                        [Machinery_Breakdown_Aggregate_Limit] ,
                        [Machinery_Breakdown_Deductible] ,
                        [Machinery_Breakdown_Deduct_Type] ,
                        [Machinery_Breakdown_PD] ,
                        [Machinery_Breakdown_Zone] ,
                        [Machinery_Breakdown_BI] ,
                        [Machinery_Breakdown_PER_ded] ,
                        [Machinery_Breakdown_Min_Deductible] ,
                        [Machinery_Breakdown_Max_Deductible] ,
                        [Machinery_Breakdown_ExchangeRate] ,
                        [Occurrence_Limit] ,
                        [Occurrence_PartOf] ,
                        [Occurrence_Attachment] ,
                        [Occurrence_ExchangeRate] ,
                        [Occurrence_Defense_InOut] ,
                        [OCC_Limits_per_Location_Project] ,
                        [Flood] ,
                        [DIC] ,
                        [Premium_100_PER] ,
                        [MB] ,
                        [OCC_Retention] ,
                        [AWAC_PER] ,
                        [EO_PER] ,
                        [Non_pay_Cancel] ,
                        [DO_PER] ,
                        [Other_PER] ,
                        [Occurrence_Layer_Number] ,
                        [Occurrence_Descript_01] ,
                        [Blended_Other_Description] ,
                        [Coverage] ,
                        [Occurrence_Descript_02] ,
                        [Other_Coverage] ,
                        [Deductible_Limit] ,
                        [Deductible_Min] ,
                        [Deductible_Max] ,
                        [Deductible_ExchangeRate] ,
                        [Property_Damage_Acct_Values_Orig] ,
                        [Average_Rates] ,
                        [Property_Damage_ExchangeRate] ,
                        [Prem_Adjustment_Frequency] ,
                        [Quake_Occ_Limit] ,
                        [Quake_Agg_Limit] ,
                        [Quake_Deductible] ,
                        [Quake_ExchangeRate] ,
                        [Quake_PD] ,
                        [Quake_Zone] ,
                        [Quake_BI] ,
                        [Quake_PER_ded] ,
                        [Quake_Min_Deductible] ,
                        [Quake_Max_Deductible] ,
                        [Per_Occurrence_Retention] ,
                        [Aggregate_Retention] ,
                        [Retention_ExchangeRate] ,
                        [Retention_Defense_InOut] ,
                        [RET_Limits_per_Location_Project] ,
                        [Reinsurance_Limit] ,
                        [Reinsurance_Deductible] ,
                        [Reinsurance_ExchangeRate] ,
                        [SelfInsuredRetention_Limit] ,
                        [SIR_Trigger] ,
                        [SIR_ExchangeRate] ,
                        [SIR_Descript_01] ,
                        [SIR_Descript_02] ,
                        [Aggregate_Sublimit_Amount] ,
                        [Aggregate_Sublimit_ExchangeRate] ,
                        [Aggregate_Sublimit_Part_of] ,
                        [Aggregate_Sublimit_Attachment] ,
                        [Aggregate_Sublimit_Defense_InOut] ,
                        [AGG_SUB_Limits_per_Location_Project] ,
                        [Non_Terrorism_Premium_100] ,
                        [AWAC_non_Terrorism_Premium] ,
                        [Terr_Prem_100] ,
                        [Terr_ExchangeRate] ,
                        [AWAC_Terr_Prem] ,
                        [TIV] ,
                        [TIV_ExchangeRate] ,
                        [Account_Description] ,
                        [Total_AWAC_G_Lim] ,
                        [Total_100_prem] ,
                        [Gross_Limit_USD] ,
                        [Total_100_Prem_USD] ,
                        [Total_AWAC_Prem_Orig] ,
                        [Total_AWAC_Prem_USD] ,
                        [Total_No_of_layers] ,
                        [AWAC_Per_Total] ,
                        [Wind_Occ_Limit] ,
                        [Wind_Agg_Limit] ,
                        [Wind_Deductible] ,
                        [Wind_PD] ,
                        [Wind_Zone] ,
                        [Wind_BI] ,
                        [Wind_Per_ded] ,
                        [Wind_Min_Deductible] ,
                        [Wind_Max_Deductible] ,
                        [Wind_ExchangeRate] ,
                        [ExtraExpense] ,
                        [ExtraExpense_ExchangeRate] ,
                        [NYFTZ]
                FROM    ##SectionDetailNoCommas
                WHERE   SectionDetailCode + SectionDetailEndorsementNumber IN (
                        SELECT  SecCode_EndorsNum
                        FROM    @STG_CBE_SECTIONDETAIL_NOCOMMAS_TMP )


        TRUNCATE TABLE edw_staging.genius.SectionDetail
	
        INSERT  INTO edw_staging.genius.SectionDetail
                ( [PolicyCode] ,
                  [SectionCode] ,
                  [SectionDetailCode] ,
                  [SectionDetailName] ,
                  [SectionDetailEndorsementNumber] ,
                  [SectionDetailEndorsementStartDate] ,
                  [SectionDetailEndorsementEndDate] ,
                  [ProductCode] ,
                  [LOBCode] ,
                  [PUCCode] ,
                  [PLCY_SD_CAPT] ,
                  [PLCY_SD_RECUR_FLG] ,
                  [PLCY_SD_FLG_5] ,
                  [PLCY_SD_FLG_6] ,
                  [PLCY_SD_CONST_CD] ,
                  [PLCY_SD_RSK_LOC_CD] ,
                  [PLCY_SD_AREA_2_CD] ,
                  [PLCY_SD_AREA_3_CD] ,
                  [PLCY_SD_GEO_CLASS_CD] ,
                  [ProductGroup_SectionCode] ,
                  [Kalido_TransactionDateTime] ,
                  [CNTNT_VAL] ,
                  [CNTNT_VAL_USD] ,
                  [BI_VAL] ,
                  [BI_VAL_USD] ,
                  [CAEQ_VAL] ,
                  [CAEQ_VAL_USD] ,
                  [FL_TX_WIND_VAL] ,
                  [FL_TX_WIND_VAL_USD] ,
                  [CA_EQ_FLG] ,
                  [EQ_FLG] ,
                  [FLOOD_FLG] ,
                  [DIC_FLG] ,
                  [MB_FLG] ,
                  [NET_ONLY_FLG] ,
                  [AWAC_PART_LYR] ,
                  [FF_COMP_NM] ,
                  [FF_PLCY_NBR] ,
                  [FF_EFF_DT] ,
                  [FF_EXP_DT] ,
                  [FF_PER_CLM_AMT] ,
                  [FF_ANN_AGG] ,
                  [FF_PREM] ,
                  [FF_PLCY_FORM] ,
                  [DAYS_TIL_PREM_DUE] ,
                  [EXT_RPTNG_PRD] ,
                  [OriginalCurrency] ,
                  [Aggregate_Liability_Limit] ,
                  [Aggregate_Liability_PartOf] ,
                  [Aggregate_Liability_Attach] ,
                  [Aggregate_Liability_Defense_InOut] ,
                  [Earthquake] ,
                  [AGG_Limits_per_Location_Project] ,
                  [AGG_Retention] ,
                  [Aggregate_Liability_Descript_01] ,
                  [Aggregare_Liability_Descript_02] ,
                  [Aggregate_Liability_ExchangeRate] ,
                  [AWAC_layer_ALAE] ,
                  [UL_layer_ALAE] ,
                  [SIR_layer_ALAE] ,
                  [AOP_Sublimit] ,
                  [AOP_Aggregate_Limit] ,
                  [AOP_Deductible] ,
                  [AOP_Deduct_Type] ,
                  [AOP__ExchangeRate] ,
                  [AOP_PD] ,
                  [AOP_Zone] ,
                  [AOP_BI] ,
                  [AOP_PER_ded] ,
                  [AOP_Min_Deductible] ,
                  [AOP_Max_Deductible] ,
                  [Acct_Values_Orig] ,
                  [Rate_Change] ,
                  [BII_Limit] ,
                  [BII_ExchangeRate] ,
                  [BII_Min] ,
                  [BII_Max] ,
                  [Buildings_Limit] ,
                  [Buildings_Min] ,
                  [Buildings_Max] ,
                  [Buildings_ExchangeRate] ,
                  [CA_EQ_Acct_Values_Orig] ,
                  [Reason_I_exposed_AWAC_capital] ,
                  [Contents_Limit] ,
                  [Contents_Min] ,
                  [Contents_Max] ,
                  [Contents_ExchangeRate] ,
                  [Loss_Record_5_year] ,
                  [Pollution_Code] ,
                  [Type_of_Count] ,
                  [Eff_Rate_Chg] ,
                  [Industry_Class] ,
                  [Alt_Exp_US] ,
                  [Alt_Exp_ROW] ,
                  [Layer_Number] ,
                  [Alt_Exposure_base_units] ,
                  [Flood_Occ_Limit] ,
                  [Flood_Agg_Limit] ,
                  [Flood_Deductible] ,
                  [Flood_ExchangeRate] ,
                  [Flood_PD] ,
                  [Flood_Zone] ,
                  [Flood_BI] ,
                  [Flood_PER_ded] ,
                  [Flood_Min_Deductible] ,
                  [Flooe_Max_Deductible] ,
                  [FL_TX_Acct_Values_Orig] ,
                  [AAL] ,
                  [FL_TX_ExchangeRate] ,
                  [Informational] ,
                  [Reinstatement_Type] ,
                  [Reinstatement_Number] ,
                  [Informational_ExchangeRate] ,
                  [Machinery_Breakdown_Sublimit] ,
                  [Machinery_Breakdown_Aggregate_Limit] ,
                  [Machinery_Breakdown_Deductible] ,
                  [Machinery_Breakdown_Deduct_Type] ,
                  [Machinery_Breakdown_PD] ,
                  [Machinery_Breakdown_Zone] ,
                  [Machinery_Breakdown_BI] ,
                  [Machinery_Breakdown_PER_ded] ,
                  [Machinery_Breakdown_Min_Deductible] ,
                  [Machinery_Breakdown_Max_Deductible] ,
                  [Machinery_Breakdown_ExchangeRate] ,
                  [Occurrence_Limit] ,
                  [Occurrence_PartOf] ,
                  [Occurrence_Attachment] ,
                  [Occurrence_ExchangeRate] ,
                  [Occurrence_Defense_InOut] ,
                  [OCC_Limits_per_Location_Project] ,
                  [Flood] ,
                  [DIC] ,
                  [Premium_100_PER] ,
                  [MB] ,
                  [OCC_Retention] ,
                  [AWAC_PER] ,
                  [EO_PER] ,
                  [Non_pay_Cancel] ,
                  [DO_PER] ,
                  [Other_PER] ,
                  [Occurrence_Layer_Number] ,
                  [Occurrence_Descript_01] ,
                  [Blended_Other_Description] ,
                  [Coverage] ,
                  [Occurrence_Descript_02] ,
                  [Other_Coverage] ,
                  [Deductible_Limit] ,
                  [Deductible_Min] ,
                  [Deductible_Max] ,
                  [Deductible_ExchangeRate] ,
                  [Property_Damage_Acct_Values_Orig] ,
                  [Average_Rates] ,
                  [Property_Damage_ExchangeRate] ,
                  [Prem_Adjustment_Frequency] ,
                  [Quake_Occ_Limit] ,
                  [Quake_Agg_Limit] ,
                  [Quake_Deductible] ,
                  [Quake_ExchangeRate] ,
                  [Quake_PD] ,
                  [Quake_Zone] ,
                  [Quake_BI] ,
                  [Quake_PER_ded] ,
                  [Quake_Min_Deductible] ,
                  [Quake_Max_Deductible] ,
                  [Per_Occurrence_Retention] ,
                  [Aggregate_Retention] ,
                  [Retention_ExchangeRate] ,
                  [Retention_Defense_InOut] ,
                  [RET_Limits_per_Location_Project] ,
                  [Reinsurance_Limit] ,
                  [Reinsurance_Deductible] ,
                  [Reinsurance_ExchangeRate] ,
                  [SelfInsuredRetention_Limit] ,
                  [SIR_Trigger] ,
                  [SIR_ExchangeRate] ,
                  [SIR_Descript_01] ,
                  [SIR_Descript_02] ,
                  [Aggregate_Sublimit_Amount] ,
                  [Aggregate_Sublimit_ExchangeRate] ,
                  [Aggregate_Sublimit_Part_of] ,
                  [Aggregate_Sublimit_Attachment] ,
                  [Aggregate_Sublimit_Defense_InOut] ,
                  [AGG_SUB_Limits_per_Location_Project] ,
                  [Non_Terrorism_Premium_100] ,
                  [AWAC_non_Terrorism_Premium] ,
                  [Terr_Prem_100] ,
                  [Terr_ExchangeRate] ,
                  [AWAC_Terr_Prem] ,
                  [TIV] ,
                  [TIV_ExchangeRate] ,
                  [Account_Description] ,
                  [Total_AWAC_G_Lim] ,
                  [Total_100_prem] ,
                  [Gross_Limit_USD] ,
                  [Total_100_Prem_USD] ,
                  [Total_AWAC_Prem_Orig] ,
                  [Total_AWAC_Prem_USD] ,
                  [Total_No_of_layers] ,
                  [AWAC_Per_Total] ,
                  [Wind_Occ_Limit] ,
                  [Wind_Agg_Limit] ,
                  [Wind_Deductible] ,
                  [Wind_PD] ,
                  [Wind_Zone] ,
                  [Wind_BI] ,
                  [Wind_Per_ded] ,
                  [Wind_Min_Deductible] ,
                  [Wind_Max_Deductible] ,
                  [Wind_ExchangeRate] ,
                  [ExtraExpense] ,
                  [ExtraExpense_ExchangeRate] ,
                  [NYFTZ]
                  , source_key
                )
                SELECT  [PolicyCode] ,
                        [SectionCode] ,
                        [SectionDetailCode] ,
                        [SectionDetailName] ,
                        [SectionDetailEndorsementNumber] ,
                        [SectionDetailEndorsementStartDate] ,
                        [SectionDetailEndorsementEndDate] ,
                        [ProductCode] ,
                        [LOBCode] ,
                        [PUCCode] ,
                        [PLCY_SD_CAPT] ,
                        [PLCY_SD_RECUR_FLG] ,
                        [PLCY_SD_FLG_5] ,
                        [PLCY_SD_FLG_6] ,
                        [PLCY_SD_CONST_CD] ,
                        [PLCY_SD_RSK_LOC_CD] ,
                        [PLCY_SD_AREA_2_CD] ,
                        [PLCY_SD_AREA_3_CD] ,
                        [PLCY_SD_GEO_CLASS_CD] ,
                        [ProductGroup_SectionCode] ,
                        [Kalido_TransactionDateTime] ,
                        [CNTNT_VAL] ,
                        [CNTNT_VAL_USD] ,
                        [BI_VAL] ,
                        [BI_VAL_USD] ,
                        [CAEQ_VAL] ,
                        [CAEQ_VAL_USD] ,
                        [FL_TX_WIND_VAL] ,
                        [FL_TX_WIND_VAL_USD] ,
                        [CA_EQ_FLG] ,
                        [EQ_FLG] ,
                        [FLOOD_FLG] ,
                        [DIC_FLG] ,
                        [MB_FLG] ,
                        [NET_ONLY_FLG] ,
                        [AWAC_PART_LYR] ,
                        [FF_COMP_NM] ,
                        [FF_PLCY_NBR] ,
                        [FF_EFF_DT] ,
                        [FF_EXP_DT] ,
                        [FF_PER_CLM_AMT] ,
                        [FF_ANN_AGG] ,
                        [FF_PREM] ,
                        [FF_PLCY_FORM] ,
                        [DAYS_TIL_PREM_DUE] ,
                        [EXT_RPTNG_PRD] ,
                        [OriginalCurrency] ,
                        [Aggregate_Liability_Limit] ,
                        [Aggregate_Liability_PartOf] ,
                        [Aggregate_Liability_Attach] ,
                        [Aggregate_Liability_Defense_InOut] ,
                        [Earthquake] ,
                        [AGG_Limits_per_Location_Project] ,
                        [AGG_Retention] ,
                        [Aggregate_Liability_Descript_01] ,
                        [Aggregare_Liability_Descript_02] ,
                        [Aggregate_Liability_ExchangeRate] ,
                        [AWAC_layer_ALAE] ,
                        [UL_layer_ALAE] ,
                        [SIR_layer_ALAE] ,
                        [AOP_Sublimit] ,
                        [AOP_Aggregate_Limit] ,
                        [AOP_Deductible] ,
                        [AOP_Deduct_Type] ,
                        [AOP__ExchangeRate] ,
                        [AOP_PD] ,
                        [AOP_Zone] ,
                        [AOP_BI] ,
                        [AOP_PER_ded] ,
                        [AOP_Min_Deductible] ,
                        [AOP_Max_Deductible] ,
                        [Acct_Values_Orig] ,
                        [Rate_Change] ,
                        [BII_Limit] ,
                        [BII_ExchangeRate] ,
                        [BII_Min] ,
                        [BII_Max] ,
                        [Buildings_Limit] ,
                        [Buildings_Min] ,
                        [Buildings_Max] ,
                        [Buildings_ExchangeRate] ,
                        [CA_EQ_Acct_Values_Orig] ,
                        [Reason_I_exposed_AWAC_capital] ,
                        [Contents_Limit] ,
                        [Contents_Min] ,
                        [Contents_Max] ,
                        [Contents_ExchangeRate] ,
                        [Loss_Record_5_year] ,
                        [Pollution_Code] ,
                        [Type_of_Count] ,
                        [Eff_Rate_Chg] ,
                        [Industry_Class] ,
                        [Alt_Exp_US] ,
                        [Alt_Exp_ROW] ,
                        [Layer_Number] ,
                        [Alt_Exposure_base_units] ,
                        [Flood_Occ_Limit] ,
                        [Flood_Agg_Limit] ,
                        [Flood_Deductible] ,
                        [Flood_ExchangeRate] ,
                        [Flood_PD] ,
                        [Flood_Zone] ,
                        [Flood_BI] ,
                        [Flood_PER_ded] ,
                        [Flood_Min_Deductible] ,
                        [Flooe_Max_Deductible] ,
                        [FL_TX_Acct_Values_Orig] ,
                        [AAL] ,
                        [FL_TX_ExchangeRate] ,
                        [Informational] ,
                        [Reinstatement_Type] ,
                        [Reinstatement_Number] ,
                        [Informational_ExchangeRate] ,
                        [Machinery_Breakdown_Sublimit] ,
                        [Machinery_Breakdown_Aggregate_Limit] ,
                        [Machinery_Breakdown_Deductible] ,
                        [Machinery_Breakdown_Deduct_Type] ,
                        [Machinery_Breakdown_PD] ,
                        [Machinery_Breakdown_Zone] ,
                        [Machinery_Breakdown_BI] ,
                        [Machinery_Breakdown_PER_ded] ,
                        [Machinery_Breakdown_Min_Deductible] ,
                        [Machinery_Breakdown_Max_Deductible] ,
                        [Machinery_Breakdown_ExchangeRate] ,
                        [Occurrence_Limit] ,
                        [Occurrence_PartOf] ,
                        [Occurrence_Attachment] ,
                        [Occurrence_ExchangeRate] ,
                        [Occurrence_Defense_InOut] ,
                        [OCC_Limits_per_Location_Project] ,
                        [Flood] ,
                        [DIC] ,
                        [Premium_100_PER] ,
                        [MB] ,
                        [OCC_Retention] ,
                        [AWAC_PER] ,
                        [EO_PER] ,
                        [Non_pay_Cancel] ,
                        [DO_PER] ,
                        [Other_PER] ,
                        [Occurrence_Layer_Number] ,
                        [Occurrence_Descript_01] ,
                        [Blended_Other_Description] ,
                        [Coverage] ,
                        [Occurrence_Descript_02] ,
                        [Other_Coverage] ,
                        [Deductible_Limit] ,
                        [Deductible_Min] ,
                        [Deductible_Max] ,
                        [Deductible_ExchangeRate] ,
                        [Property_Damage_Acct_Values_Orig] ,
                        [Average_Rates] ,
                        [Property_Damage_ExchangeRate] ,
                        [Prem_Adjustment_Frequency] ,
                        [Quake_Occ_Limit] ,
                        [Quake_Agg_Limit] ,
                        [Quake_Deductible] ,
                        [Quake_ExchangeRate] ,
                        [Quake_PD] ,
                        [Quake_Zone] ,
                        [Quake_BI] ,
                        [Quake_PER_ded] ,
                        [Quake_Min_Deductible] ,
                        [Quake_Max_Deductible] ,
                        [Per_Occurrence_Retention] ,
                        [Aggregate_Retention] ,
                        [Retention_ExchangeRate] ,
                        [Retention_Defense_InOut] ,
                        [RET_Limits_per_Location_Project] ,
                        [Reinsurance_Limit] ,
                        [Reinsurance_Deductible] ,
                        [Reinsurance_ExchangeRate] ,
                        [SelfInsuredRetention_Limit] ,
                        [SIR_Trigger] ,
                        [SIR_ExchangeRate] ,
                        [SIR_Descript_01] ,
                        [SIR_Descript_02] ,
                        [Aggregate_Sublimit_Amount] ,
                        [Aggregate_Sublimit_ExchangeRate] ,
                        [Aggregate_Sublimit_Part_of] ,
                        [Aggregate_Sublimit_Attachment] ,
                        [Aggregate_Sublimit_Defense_InOut] ,
                        [AGG_SUB_Limits_per_Location_Project] ,
                        [Non_Terrorism_Premium_100] ,
                        [AWAC_non_Terrorism_Premium] ,
                        [Terr_Prem_100] ,
                        [Terr_ExchangeRate] ,
                        [AWAC_Terr_Prem] ,
                        [TIV] ,
                        [TIV_ExchangeRate] ,
                        [Account_Description] ,
                        [Total_AWAC_G_Lim] ,
                        [Total_100_prem] ,
                        [Gross_Limit_USD] ,
                        [Total_100_Prem_USD] ,
                        [Total_AWAC_Prem_Orig] ,
                        [Total_AWAC_Prem_USD] ,
                        [Total_No_of_layers] ,
                        [AWAC_Per_Total] ,
                        [Wind_Occ_Limit] ,
                        [Wind_Agg_Limit] ,
                        [Wind_Deductible] ,
                        [Wind_PD] ,
                        [Wind_Zone] ,
                        [Wind_BI] ,
                        [Wind_Per_ded] ,
                        [Wind_Min_Deductible] ,
                        [Wind_Max_Deductible] ,
                        [Wind_ExchangeRate] ,
                        [ExtraExpense] ,
                        [ExtraExpense_ExchangeRate] ,
                        [NYFTZ]
                        , @source_key AS source_key
                FROM    @STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX 

--EXEC sp_rename 'STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX', 'STG_CBE_SECTIONDETAIL_NOCOMMAS'

--Coverage
        DECLARE @STG_CBE_Coverage_NOCOMMAS_TMP TABLE
            (
              [CoverageCode] [VARCHAR](200) NOT NULL ,
              [CoverageEndorsementNumber] [VARCHAR](200) NOT NULL ,
              CovCode_EndorsNum VARCHAR(400) PRIMARY KEY
            )

        INSERT  INTO @STG_CBE_Coverage_NOCOMMAS_TMP
                ( [CoverageCode] ,
                  [CoverageEndorsementNumber] ,
                  CovCode_EndorsNum
                )
                SELECT  CoverageCode ,
                        MAX(CoverageEndorsementNumber) --AS CoverageEndorsementNumber
                        ,
                        CoverageCode + MAX(CoverageEndorsementNumber)
                FROM    ##CoverageNoCommas
                GROUP BY CoverageCode
		
        DECLARE @STG_CBE_Coverage_NOCOMMAS_MAX TABLE
            (
              [PolicyCode] [VARCHAR](200) NULL ,
              [SectionCode] [VARCHAR](20) NULL ,
              [SectionDetailCode] [VARCHAR](200) NULL ,
              [CoverageCode] [VARCHAR](200) NOT NULL ,
              [CoverageEndorsementNumber] [VARCHAR](200) NOT NULL ,
              [CoverageName] [VARCHAR](200) NULL ,
              [CoverageCategory] [VARCHAR](200) NULL ,
              [CoverageType] [VARCHAR](200) NULL ,
              [CoverageEndorsementStartDate] [VARCHAR](200) NULL ,
              [CoverageEndorsementEndDate] [VARCHAR](200) NULL ,
              [Kalido_TransactionDateTime] [VARCHAR](200) NULL ,
              [CoverageOrigCurrency] [VARCHAR](200) NULL ,
              [Deductible1Currency] [VARCHAR](200) NULL ,
              [Deductible2Currency] [VARCHAR](200) NULL ,
              [PremiumRate] [VARCHAR](200) NULL ,
              [Premium] [VARCHAR](200) NULL ,
              [PremiumUSD] [VARCHAR](30) NULL ,
              [ExchangeRate] [VARCHAR](20) NULL ,
              [RatingBasisAmount] [VARCHAR](200) NULL ,
              [LimitAmount] [VARCHAR](200) NULL ,
              [LimitAmountUSD] [VARCHAR](200) NULL ,
              [Deductible1] [VARCHAR](200) NULL ,
              [Deductible1USD] [VARCHAR](200) NULL ,
              [Deductible2] [VARCHAR](200) NULL ,
              [Deductible2USD] [VARCHAR](200) NULL ,
              [COV_FLG_1] [VARCHAR](20) NULL ,
              [COV_FLG_2] [VARCHAR](20) NULL ,
              [COV_FLG_3] [VARCHAR](20) NULL ,
              [COV_NBR_1] [VARCHAR](200) NULL ,
              [COV_EXT_CD_1] [VARCHAR](20) NULL ,
              [COV_EXT_CD_2] [VARCHAR](20) NULL ,
              [COV_EXT_DT_1] [VARCHAR](20) NULL ,
              [COV_EXT_DT_2] [VARCHAR](20) NULL ,
              [COV_EXT_DT_3] [VARCHAR](20) NULL ,
              [COV_EXT_DT_4] [VARCHAR](20) NULL ,
              [COV_EXT_NBR_1] [VARCHAR](50) NULL ,
              [COV_EXT_NBR_2] [VARCHAR](50) NULL ,
              [COV_EXT_NBR_3] [VARCHAR](50) NULL ,
              [COV_EXT_NBR_4] [VARCHAR](50) NULL ,
              [COV_EXT_NBR_5] [VARCHAR](50) NULL ,
              [COV_EXT_NBR_6] [VARCHAR](50) NULL ,
              [COV_NARTVE] [VARCHAR](1200) NULL ,
              [COV_EXT_REF_1] [VARCHAR](20) NULL ,
              [COV_EXT_REF_2] [VARCHAR](20) NULL ,
              [COV_ProductCode] [VARCHAR](20) NULL ,
              [COV_POLL_CD] [VARCHAR](50) NULL ,
              [COV_IND_CLASS] [VARCHAR](50) NULL ,
              [NJ_SURPLUS] [VARCHAR](50) NULL ,
              [AUDITABLE] [VARCHAR](50) NULL ,
              [ADMITTED] [VARCHAR](50) NULL ,
              [EXEMPT] [VARCHAR](50) NULL ,
              [SUB_PROD_COMM_PCT] [VARCHAR](50) NULL ,
              [COV_PK_ID] INT IDENTITY(1, 1)
                              PRIMARY KEY
            )

        INSERT  INTO @STG_CBE_Coverage_NOCOMMAS_MAX
                ( [PolicyCode] ,
                  [SectionCode] ,
                  [SectionDetailCode] ,
                  [CoverageCode] ,
                  [CoverageEndorsementNumber] ,
                  [CoverageName] ,
                  [CoverageCategory] ,
                  [CoverageType] ,
                  [CoverageEndorsementStartDate] ,
                  [CoverageEndorsementEndDate] ,
                  [Kalido_TransactionDateTime] ,
                  [CoverageOrigCurrency] ,
                  [Deductible1Currency] ,
                  [Deductible2Currency] ,
                  [PremiumRate] ,
                  [Premium] ,
                  [PremiumUSD] ,
                  [ExchangeRate] ,
                  [RatingBasisAmount] ,
                  [LimitAmount] ,
                  [LimitAmountUSD] ,
                  [Deductible1] ,
                  [Deductible1USD] ,
                  [Deductible2] ,
                  [Deductible2USD] ,
                  [COV_FLG_1] ,
                  [COV_FLG_2] ,
                  [COV_FLG_3] ,
                  [COV_NBR_1] ,
                  [COV_EXT_CD_1] ,
                  [COV_EXT_CD_2] ,
                  [COV_EXT_DT_1] ,
                  [COV_EXT_DT_2] ,
                  [COV_EXT_DT_3] ,
                  [COV_EXT_DT_4] ,
                  [COV_EXT_NBR_1] ,
                  [COV_EXT_NBR_2] ,
                  [COV_EXT_NBR_3] ,
                  [COV_EXT_NBR_4] ,
                  [COV_EXT_NBR_5] ,
                  [COV_EXT_NBR_6] ,
                  [COV_NARTVE] ,
                  [COV_EXT_REF_1] ,
                  [COV_EXT_REF_2] ,
                  [COV_ProductCode] ,
                  [COV_POLL_CD] ,
                  [COV_IND_CLASS] ,
                  [NJ_SURPLUS] ,
                  [AUDITABLE] ,
                  [ADMITTED] ,
                  [EXEMPT] ,
                  [SUB_PROD_COMM_PCT]
                )
                SELECT  [PolicyCode] ,
                        [SectionCode] ,
                        [SectionDetailCode] ,
                        [CoverageCode] ,
                        [CoverageEndorsementNumber] ,
                        [CoverageName] ,
                        [CoverageCategory] ,
                        [CoverageType] ,
                        [CoverageEndorsementStartDate] ,
                        [CoverageEndorsementEndDate] ,
                        [Kalido_TransactionDateTime] ,
                        [CoverageOrigCurrency] ,
                        [Deductible1Currency] ,
                        [Deductible2Currency] ,
                        [PremiumRate] ,
                        [Premium] ,
                        [PremiumUSD] ,
                        [ExchangeRate] ,
                        [RatingBasisAmount] ,
                        [LimitAmount] ,
                        [LimitAmountUSD] ,
                        [Deductible1] ,
                        [Deductible1USD] ,
                        [Deductible2] ,
                        [Deductible2USD] ,
                        [COV_FLG_1] ,
                        [COV_FLG_2] ,
                        [COV_FLG_3] ,
                        [COV_NBR_1] ,
                        [COV_EXT_CD_1] ,
                        [COV_EXT_CD_2] ,
                        [COV_EXT_DT_1] ,
                        [COV_EXT_DT_2] ,
                        [COV_EXT_DT_3] ,
                        [COV_EXT_DT_4] ,
                        [COV_EXT_NBR_1] ,
                        [COV_EXT_NBR_2] ,
                        [COV_EXT_NBR_3] ,
                        [COV_EXT_NBR_4] ,
                        [COV_EXT_NBR_5] ,
                        [COV_EXT_NBR_6] ,
                        [COV_NARTVE] ,
                        [COV_EXT_REF_1] ,
                        [COV_EXT_REF_2] ,
                        [COV_ProductCode] ,
                        [COV_POLL_CD] ,
                        [COV_IND_CLASS] ,
                        [NJ_SURPLUS] ,
                        [AUDITABLE] ,
                        [ADMITTED] ,
                        [EXEMPT] ,
                        [SUB_PROD_COMM_PCT]
                FROM    ##CoverageNoCommas
                WHERE   CoverageCode + CoverageEndorsementNumber IN (
                        SELECT  CovCode_EndorsNum
                        FROM    @STG_CBE_Coverage_NOCOMMAS_TMP )


        TRUNCATE TABLE edw_staging.genius.Coverage

        INSERT  INTO edw_staging.genius.Coverage
                ( [PolicyCode] ,
                  [SectionCode] ,
                  [SectionDetailCode] ,
                  [CoverageCode] ,
                  [CoverageEndorsementNumber] ,
                  [CoverageName] ,
                  [CoverageCategory] ,
                  [CoverageType] ,
                  [CoverageEndorsementStartDate] ,
                  [CoverageEndorsementEndDate] ,
                  [Kalido_TransactionDateTime] ,
                  [CoverageOrigCurrency] ,
                  [Deductible1Currency] ,
                  [Deductible2Currency] ,
                  [PremiumRate] ,
                  [Premium] ,
                  [PremiumUSD] ,
                  [ExchangeRate] ,
                  [RatingBasisAmount] ,
                  [LimitAmount] ,
                  [LimitAmountUSD] ,
                  [Deductible1] ,
                  [Deductible1USD] ,
                  [Deductible2] ,
                  [Deductible2USD] ,
                  [COV_FLG_1] ,
                  [COV_FLG_2] ,
                  [COV_FLG_3] ,
                  [COV_NBR_1] ,
                  [COV_EXT_CD_1] ,
                  [COV_EXT_CD_2] ,
                  [COV_EXT_DT_1] ,
                  [COV_EXT_DT_2] ,
                  [COV_EXT_DT_3] ,
                  [COV_EXT_DT_4] ,
                  [COV_EXT_NBR_1] ,
                  [COV_EXT_NBR_2] ,
                  [COV_EXT_NBR_3] ,
                  [COV_EXT_NBR_4] ,
                  [COV_EXT_NBR_5] ,
                  [COV_EXT_NBR_6] ,
                  [COV_NARTVE] ,
                  [COV_EXT_REF_1] ,
                  [COV_EXT_REF_2] ,
                  [COV_ProductCode] ,
                  [COV_POLL_CD] ,
                  [COV_IND_CLASS] ,
                  [NJ_SURPLUS] ,
                  [AUDITABLE] ,
                  [ADMITTED] ,
                  [EXEMPT] ,
                  [SUB_PROD_COMM_PCT]
                  , source_key
                )
                SELECT  [PolicyCode] ,
                        [SectionCode] ,
                        [SectionDetailCode] ,
                        [CoverageCode] ,
                        [CoverageEndorsementNumber] ,
                        [CoverageName] ,
                        [CoverageCategory] ,
                        [CoverageType] ,
                        [CoverageEndorsementStartDate] ,
                        [CoverageEndorsementEndDate] ,
                        [Kalido_TransactionDateTime] ,
                        [CoverageOrigCurrency] ,
                        [Deductible1Currency] ,
                        [Deductible2Currency] ,
                        [PremiumRate] ,
                        [Premium] ,
                        [PremiumUSD] ,
                        [ExchangeRate] ,
                        [RatingBasisAmount] ,
                        [LimitAmount] ,
                        [LimitAmountUSD] ,
                        [Deductible1] ,
                        [Deductible1USD] ,
                        [Deductible2] ,
                        [Deductible2USD] ,
                        [COV_FLG_1] ,
                        [COV_FLG_2] ,
                        [COV_FLG_3] ,
                        [COV_NBR_1] ,
                        [COV_EXT_CD_1] ,
                        [COV_EXT_CD_2] ,
                        [COV_EXT_DT_1] ,
                        [COV_EXT_DT_2] ,
                        [COV_EXT_DT_3] ,
                        [COV_EXT_DT_4] ,
                        [COV_EXT_NBR_1] ,
                        [COV_EXT_NBR_2] ,
                        [COV_EXT_NBR_3] ,
                        [COV_EXT_NBR_4] ,
                        [COV_EXT_NBR_5] ,
                        [COV_EXT_NBR_6] ,
                        [COV_NARTVE] ,
                        [COV_EXT_REF_1] ,
                        [COV_EXT_REF_2] ,
                        [COV_ProductCode] ,
                        [COV_POLL_CD] ,
                        [COV_IND_CLASS] ,
                        [NJ_SURPLUS] ,
                        [AUDITABLE] ,
                        [ADMITTED] ,
                        [EXEMPT] ,
                        [SUB_PROD_COMM_PCT]
                        , @source_key AS source_key
                FROM    @STG_CBE_Coverage_NOCOMMAS_MAX
                                                                                                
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
                                                                                                
        --COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        --IF @@TRANCOUNT > 0
        --    BEGIN
        --        ROLLBACK TRANSACTION;
        --    END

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

