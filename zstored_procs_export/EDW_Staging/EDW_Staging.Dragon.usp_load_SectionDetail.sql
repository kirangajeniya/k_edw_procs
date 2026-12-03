-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_SectionDetail


CREATE PROCEDURE [Dragon].[usp_load_SectionDetail]
AS

   /*****************************************************************************
	**		Name:	Dragon.Dragon.usp_load_SectionDetail
	**		Desc:	Load Dragon Section Detail Tables
	**      Modifier:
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

	
        BEGIN TRANSACTION; 

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'DRAGON';
        

			truncate table src_drw_db.dbo.DRW_RISK_LOC_STATE
			truncate table src_drw_db.dbo.DRW_RISK_LOC_STATE_FINAL
			truncate table src_drw_db.dbo.DRW_PLCY_SD_RECUR_FLG

			insert into src_drw_db.dbo.DRW_RISK_LOC_STATE
			select distinct case when len(policy_subid) < 6 then replicate('0',6-len(policy_subid)) + policy_subid else policy_subid end as policy_subid, policy_account_state
			from src_drw_db.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
      WHERE policy_account_state IS NOT NULL  -- 

			insert into src_drw_db.dbo.DRW_RISK_LOC_STATE_FINAL
			select distinct policy_subid, count(policy_account_state) as counter
			from  src_drw_db.dbo.DRW_RISK_LOC_STATE
			group by policy_subid
			having count(policy_account_state) > 1

			insert into src_drw_db.dbo.DRW_PLCY_SD_RECUR_FLG
			SELECT subid as rf_SUBID,CASE when NON_RENEWABLE_INDICATOR = 'Yes' then 'No' else
					  CASE when NEW_BUSINESS_RUNOFF = 'Yes' then 'No' else
					  CASE
						 WHEN EXISTS
								 (SELECT 1
									FROM SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
								   WHERE policy_subid = case when len(V_EDW_SUBMISSION_FULL_WITH_CDC.subid) < 6 then replicate('0',6-len(V_EDW_SUBMISSION_FULL_WITH_CDC.subid)) + V_EDW_SUBMISSION_FULL_WITH_CDC.subid else V_EDW_SUBMISSION_FULL_WITH_CDC.subid end
										 AND policy_trx_reason in ('Run Off','Process ERP','Process Unlimited ERP'))
						 THEN 'No' ELSE 'Yes' END END END AS PLCY_SD_RECUR_FLG
				 FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC


--	EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL

		
			DELETE EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL WHERE PolicyCode LIKE 'CLM%'

			DELETE FROM   EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL 
			WHERE  PolicyCode IN (SELECT  DISTINCT CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta )


					INSERT INTO EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL
					SELECT 
							[PolicyCode]						= CASE  WHEN LEN(pol.subid) < 6 THEN  REPLICATE('0',6-LEN(pol.subid)) + pol.subid ELSE pol.subid end,
							[SectionCode]						= CASE  WHEN LEN(pol.subid) < 6 THEN  REPLICATE('0',6-LEN(pol.subid)) + pol.subid ELSE pol.subid END + '01',
							[SectionDetailCode]					= CASE  WHEN rl.policy_account_state is null THEN  
																	   CASE  WHEN LEN(pol.subid) < 6 THEN  REPLICATE('0',6-LEN(pol.subid)) + pol.subid ELSE pol.subid END + '01001' 
																  ELSE CASE  WHEN LEN(pol.subid) < 6 THEN  REPLICATE('0',6-LEN(pol.subid)) + pol.subid ELSE pol.subid END + '01001' + rl.policy_account_state end,
							[SectionDetailName]					= 'Liability - Single Section',
							[SectionDetailEndorsementNumber]	= '000',
							[SectionDetailEndorsementStartDate] = pol.subeffdate,
							[SectionDetailEndorsementEndDate]	= pol.subexpdate,
							[ProductCode]						= upper(left(replace(replace(replace(replace(productcode,' ',''),'/',''),'-',''),'&',''),25)),
							[LOBCode]							= ISNULL(lob.LOB_CD,'-9999'), -- check
							[PUCCode]							= ISNULL(pol.PUC_CODE, '-9999'),
							[PLCY_SD_RSK_LOC_CD]				= CASE WHEN LS.INSUREDCOUNTRY IS NULL THEN ins.domicileregion ELSE 
																	 CASE LS.INSUREDCOUNTRY 
																		when 'United States' then 'NAMER'
																		when 'Canada' then 'NAMER'
																		when 'United Kingdom' then 'EUROP'
																		when 'Bermuda' then 'CARIB'
																		when 'Switzerland' then 'EUROP'
																		when 'Italy' then 'EUROP'
																		when 'Colombia' then 'SAMER'
																		when 'France' then 'EUROP'
																		when 'Germany' then 'EUROP'
																		when 'Gibraltar' then 'EUROP'
																		when 'Hong Kong' then 'ASIA'
																		when 'Ireland' then 'EUROP'
																		when 'Luxembourg' then 'EUROP'
																		when 'Malta' then 'EUROP'
																		when 'Mexico' then 'CAMER'
																		when 'Spain' then 'EUROP'
																		else 'NAMER' END END, 
							[PLCY_SD_AREA_2_CD]					= CASE WHEN LS.INSUREDCOUNTRY IS NULL then ins.domicilecountry ELSE 
																	 CASE LS.INSUREDCOUNTRY 
																		when 'United States' then 'USA'
																		when 'Canada' then 'CANAD'
																		when 'United Kingdom' then 'UK'
																		when 'Bermuda' then 'BERMU'
																		when 'Switzerland' then 'SWITZ'
																		when 'Italy' then 'ITALY'
																		when 'Colombia' then 'COLOM'
																		when 'France' then 'FRANC'
																		when 'Germany' then 'GERMA'
																		when 'Gibraltar' then 'GIBRA'
																		when 'Hong Kong' then 'HKONG'
																		when 'Ireland' then 'IRE'
																		when 'Luxembourg' then 'LUXEM'
																		when 'Malta' then 'MALTA'
																		when 'Mexico' then 'MEXIC'
																		when 'Spain' then 'SPAIN'
																		else 'USA' END END,
							[PLCY_SD_AREA_3_CD]					= isnull(rl.policy_account_state,case when LS.INSUREDSTATE is null then ins.DomicileState else
																	 case LS.INSUREDSTATE
																	   when 'England' then 'UKENG'
																	   when 'Scotland' then 'UKSCO'
																	   when 'Guernsey' then 'UKGU'
																	   when 'Isle of Man' then 'UKIM'
																	   when 'Isle of Wight' then 'UKIW'
																	   when 'Jersey' then 'UKJE'
																	   when 'Northern Ireland' then 'UKNI'
																	   when 'Wales' then 'UKWA'
																	   when 'QC' then 'QB'
																	   else  LS.INSUREDSTATE collate database_default END END), 
							[PLCY_SD_GEO_CLASS_CD]				= 'NAMR',
							[ProductGroup_SectionCode]			= ISNULL(lob.SectionCode,'-9999'), -- check
							[Kalido_TransactionDateTime]		= pol.subeffdate,
							[OriginalCurrency]					= ORIGINAL_CURRENCY_CODE,
							[Aggregate_Liability_Limit]			= subagglimit,
							[Aggregate_Liability_PartOf]		= subpartoflimit,
							[Aggregate_Liability_Attach]		= pol.subattachpoint,
							[Aggregate_Liability_Defense_InOut]	= pol.subdefenseivo,
							[AGG_Retention]						= pol.subexcess_primaryretention,
							[Occurrence_Limit]					= subindlimit,
							[Occurrence_PartOf]					= subpartoflimit,
							[Occurrence_Attachment]				= pol.subattachpoint,
							[Occurrence_ExchangeRate]			= EXCHANGE_RATE,
							[Occurrence_Defense_InOut]			= pol.subdefenseivo,
							[Total_AWAC_Prem_Orig]				= CASE  WHEN EXCHANGE_RATE = '1' THEN  pol.subpremium ELSE cast(cast(pol.subpremium as decimal(38,15))/cast(EXCHANGE_RATE as decimal(38,15)) as decimal(20,2)) end,
							[Total_AWAC_Prem_USD]				= pol.subpremium,
							PLCY_SD_FLG_5						= ISNULL(HAZARDGROUP,'Uncoded'),
							INDUSTRY_CLASS						= ISNULL(INDUSTRYCLASS,'Uncoded'),
							PLCY_SD_RECUR_FLG                   = ISNULL(recur_flg.PLCY_SD_RECUR_FLG,'No')

					FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC			as pol

						LEFT OUTER JOIN  EDW_Staging.dbo.MAP_DRW_ASSURED		as ins			ON 'DRA' + pol.subaccid = ins.companycode
						LEFT OUTER JOIN  DM_DATASTANDARD.dragon.MAP_LOB_DRAGON	as lob			ON pol.subedwlob = lob.LOB_CD
						LEFT OUTER JOIN  SRC_DRW_DB.dbo.DRW_RISK_LOC_STATE		as rl			ON CASE  WHEN LEN(pol.subid) < 6 THEN  REPLICATE('0',6-LEN(pol.subid)) + pol.subid ELSE pol.subid END = rl.policy_subid
						LEFT OUTER JOIN  SRC_DRW_DB.dbo.DRW_PLCY_SD_RECUR_FLG	as recur_flg	ON pol.SUBID = recur_flg.rf_SUBID
						LEFT OUTER JOIN  EDW_PREPROD.dbo.LOOKUP_SUBMISSION		as LS			ON LS.SUBID = pol.SUBID

					WHERE pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)



			truncate table EDW_Staging.Dragon.SectionDetail

			INSERT INTO EDW_Staging.Dragon.SectionDetail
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
						   ,[SIR_TRIGGER_TEXT]
						   ,[AAL_TEXT]
						   ,[SUBAUTOATTACH]
						   ,[SUBAUTOPRIMARYLIMIT]
						   ,[SUBPREMOPSATTACH]
						   ,[SUBPREMOPSPRIMARYLIMIT]
						   ,[SUBPRODUCTSATTACH]
						   ,[SUBPRODUCTSPRIMARYLIMIT]
						   ,[SUBPOLLUTIONATTACH]
						   ,[SUBPOLLUTIONPRIMARYLIMIT]
						   ,[join_PolicyCode]
						   ,[join_SectionCode]
						   ,[join_SectionDetailCode]
						   ,[source_key])

						SELECT 
							sd.PolicyCode,						
							sd.SectionCode,						
							sd.SectionDetailCode,					
							sd.SectionDetailName,					
							sd.SectionDetailEndorsementNumber,	
							sd.SectionDetailEndorsementStartDate, 
							sd.SectionDetailEndorsementEndDate,	
							sd.ProductCode,						
							sd.LOBCode,							
							sd.PUCCode,							
							'Uncoded' as [PLCY_SD_CAPT],							
							sd.PLCY_SD_RECUR_FLG,				
							sd.PLCY_SD_FLG_5,
							'DARWIN' as [PLCY_SD_FLG_6],							
							sd.PLCY_SD_RSK_LOC_CD,
							case when rs_sd.be_id is null then isnull(rc_sd.RISK_LOC_CTRY_CD,sd.PLCY_SD_AREA_2_CD) else sd.PLCY_SD_AREA_2_CD end as PLCY_SD_AREA_2_CD,
							isnull(rs_sd.RISK_LOC_ST_CD,CASE when rc_sd.be_id is null THEN sd.PLCY_SD_AREA_3_CD ELSE 'MISC' END) as PLCY_SD_AREA_3_CD,
							sd.PLCY_SD_GEO_CLASS_CD,				
							sd.ProductGroup_SectionCode,			
							sd.Kalido_TransactionDateTime,	
							'0' as [CNTNT_VAL],
							'0' as [CNTNT_VAL_USD],
							'0' as [BI_VAL],
							'0' as [BI_VAL_USD],
							'0' as [CAEQ_VAL],
							'0' as [CAEQ_VAL_USD],
							'0' as [FL_TX_WIND_VAL],
							'0' as [FL_TX_WIND_VAL_USD],
							'Uncoded' as [CA_EQ_FLG],
							'Uncoded' as [EQ_FLG],
							'Uncoded' as [FLOOD_FLG],
							'Uncoded' as [DIC_FLG],
							'Uncoded' as [MB_FLG],
							'Uncoded' as [NET_ONLY_FLG],
							'0' as [AWAC_PART_LYR],
							'0' as [FF_COMP_NM],
							'0' as [FF_PLCY_NBR],
							'01/01/1900' as [FF_EFF_DT],
							'01/01/1900' as [FF_EXP_DT],
							'0' as [FF_PER_CLM_AMT],
							'0' as [FF_ANN_AGG],
							'0' as [FF_PREM],
							'0' as [FF_PLCY_FORM],
							'0' as [DAYS_TIL_PREM_DUE],
							'0' as [EXT_RPTNG_PRD],
							sd.OriginalCurrency,					
							ISNULL(sd.Aggregate_Liability_Limit,'0') as Aggregate_Liability_Limit,			
							ISNULL(sd.Aggregate_Liability_PartOf,'0') as Aggregate_Liability_PartOf,		
							ISNULL(sd.Aggregate_Liability_Attach,'0') as Aggregate_Liability_Attach,		
							isnull(sd.Aggregate_Liability_Defense_InOut,'Uncoded') as Aggregate_Liability_Defense_InOut,	
							'0' as Earthquake,
							'0' as AGG_Limits_per_Location_Project,
							isnull(sd.AGG_Retention,'0') as AGG_Retention,		
							'0' as [Aggregate_Liability_Descript_01],
							'0' as [Aggregare_Liability_Descript_02],
							sd.Occurrence_ExchangeRate as [Aggregate_Liability_ExchangeRate],			
							'0' as [AWAC_layer_ALAE],
							'0' as [UL_layer_ALAE],
							'0' as [SIR_layer_ALAE],
							0.000000000000000 as [AOP_Sublimit],
							0.000000000000000 as [AOP_Aggregate_Limit],
							0.000000000000000 as [AOP_Deductible],
							'Uncoded' as [AOP_Deduct_Type],
							0.000000000000000 as [AOP__ExchangeRate],
							'0' as [AOP_PD],
							'Uncoded' as [AOP_Zone],
							'Uncoded' as [AOP_BI],
							0.000000000000000 as [AOP_PER_ded],
							0.000000000000000 as [AOP_Min_Deductible],
							0.000000000000000 as [AOP_Max_Deductible],
							'0' as [Acct_Values_Orig],
							'0' as [Rate_Change],
							0.000000000000000 as [BII_Limit],
							0.000000000000000 as [BII_ExchangeRate],
							0.000000000000000 as [BII_Min],
							0.000000000000000 as [BII_Max],
							0.000000000000000 as [Buildings_Limit],
							0.000000000000000 as [Buildings_Min],
							0.000000000000000 as [Buildings_Max],
							0.000000000000000 as [Buildings_ExchangeRate],
							0.000000000000000 as [CA_EQ_Acct_Values_Orig],
							'0' as [Reason_I_exposed_AWAC_capital],
							0.000000000000000 as [Contents_Limit],
							0.000000000000000 as [Contents_Min],
							0.000000000000000 as [Contents_Max],
							0.000000000000000 as [Contents_ExchangeRate],
							'0' as [Loss_Record_5_year],
							'0' as [Pollution_Code],
							'0' as [Type_of_Count],
							'0' as [Eff_Rate_Chg],
							sd.Industry_Class, 
							'Uncoded' as [Alt_Exp_US],
							'Uncoded' as [Alt_Exp_ROW],
							'0' as [Layer_Number],
							'0' as [Alt_Exposure_base_units],
							0.000000000000000 as [Flood_Occ_Limit],
							0.000000000000000 as [Flood_Agg_Limit],
							0.000000000000000 as [Flood_Deductible],
							0.000000000000000 as [Flood_ExchangeRate],
							'0' as [Flood_PD],
							'Uncoded' as [Flood_Zone],
							'0' as [Flood_BI],
							'0' as [Flood_PER_ded],
							0.000000000000000 as [Flood_Min_Deductible],
							0.000000000000000 as [Flooe_Max_Deductible],
							0.000000000000000 as [FL_TX_Acct_Values_Orig],
							0.000000000000000 as [AAL],
							0.000000000000000 as [FL_TX_ExchangeRate],
							'Uncoded' as [Informational],
							'Uncoded' as [Reinstatement_Type],
							'0' as [Reinstatement_Number],
							'0' as [Informational_ExchangeRate],
							0.000000000000000 as [Machinery_Breakdown_Sublimit],
							0.000000000000000 as [Machinery_Breakdown_Aggregate_Limit],
							0.000000000000000 as [Machinery_Breakdown_Deductible],
							'0' as [Machinery_Breakdown_Deduct_Type],
							'0' as [Machinery_Breakdown_PD],
							'Uncoded' as [Machinery_Breakdown_Zone],
							'0' as [Machinery_Breakdown_BI],
							0.000000000000000 as [Machinery_Breakdown_PER_ded],
							0.000000000000000 as [Machinery_Breakdown_Min_Deductible],
							0.000000000000000 as [Machinery_Breakdown_Max_Deductible],
							0.000000000000000 as [Machinery_Breakdown_ExchangeRate],
							ISNULL(sd.Occurrence_Limit,'0') as Occurrence_Limit,					
							ISNULL(sd.Occurrence_PartOf,'0') as Occurrence_PartOf ,					
							ISNULL(sd.Occurrence_Attachment,'0') as Occurrence_Attachment,				
							sd.Occurrence_ExchangeRate,			
							isnull(sd.Occurrence_Defense_InOut,'Uncoded') as Occurrence_Defense_InOut,			
							0.000000000000000 as [OCC_Limits_per_Location_Project],
							0.000000000000000 as [Flood],
							'0' as [DIC],
							0.000000000000000 as [Premium_100_PER],
							'Uncoded' as [MB],
							0.000000000000000 as [OCC_Retention],
							0.000000000000000 as [AWAC_PER],
							0.000000000000000 as [EO_PER],
							'Uncoded' as [Non_pay_Cancel],
							0.000000000000000 as [DO_PER],
							0.000000000000000 as [Other_PER],
							0.000000000000000 as [Occurrence_Layer_Number],
							sd.PLCY_SD_AREA_3_CD as [Occurrence_Descript_01],					
							'Uncoded' as [Blended_Other_Description],
							'Uncoded' as [Coverage],
							'Uncoded' as [Occurrence_Descript_02],
							'Uncoded' as [Other_Coverage],
							0.000000000000000 as [Deductible_Limit],
							0.000000000000000 as [Deductible_Min],
							0.000000000000000 as [Deductible_Max],
							0.000000000000000 as [Deductible_ExchangeRate],
							0.000000000000000 as [Property_Damage_Acct_Values_Orig],
							'0' as [Average_Rates],
							0.000000000000000 as [Property_Damage_ExchangeRate],
							'0' as [Prem_Adjustment_Frequency],
							0.000000000000000 as [Quake_Occ_Limit],
							0.000000000000000 as [Quake_Agg_Limit],
							0.000000000000000 as [Quake_Deductible],
							0.000000000000000 as [Quake_ExchangeRate],
							'0' as [Quake_PD],
							'Uncoded' as [Quake_Zone],
							'0' as [Quake_BI],
							0.000000000000000 as [Quake_PER_ded],
							0.000000000000000 as [Quake_Min_Deductible],
							0.000000000000000 as [Quake_Max_Deductible],
							0.000000000000000 as [Per_Occurrence_Retention],
							isnull(sd.AGG_Retention,'0') as [Aggregate_Retention],
							0.000000000000000 as [Retention_ExchangeRate],
							'0' as [Retention_Defense_InOut],
							'0' as [RET_Limits_per_Location_Project],
							0.000000000000000 as [Reinsurance_Limit],
							0.000000000000000 as [Reinsurance_Deductible],
							0.000000000000000 as [Reinsurance_ExchangeRate],
							0.000000000000000 as [SelfInsuredRetention_Limit],
							0.000000000000000 as [SIR_Trigger],
							0.000000000000000 as [SIR_ExchangeRate],
							'Uncoded' as [SIR_Descript_01],
							'Uncoded' as [SIR_Descript_02],
							0.000000000000000 as [Aggregate_Sublimit_Amount],
							0.000000000000000 as [Aggregate_Sublimit_ExchangeRate],
							0.000000000000000 as [Aggregate_Sublimit_Part_of],
							0.000000000000000 as [Aggregate_Sublimit_Attachment],
							'0' as [Aggregate_Sublimit_Defense_InOut],
							'0' as [AGG_SUB_Limits_per_Location_Project],
							0.000000000000000 as [Non_Terrorism_Premium_100],
							0.000000000000000 as [AWAC_non_Terrorism_Premium],
							'0' as [Terr_Prem_100],
							0.000000000000000 as [Terr_ExchangeRate],
							0.000000000000000 as [AWAC_Terr_Prem],
							0.000000000000000 as [TIV],
							0.000000000000000 as [TIV_ExchangeRate],
							'0' as [Account_Description],
							0.000000000000000 as [Total_AWAC_G_Lim],
							0.000000000000000 as [Total_100_prem],
							0.000000000000000 as [Gross_Limit_USD],
							0.000000000000000 as [Total_100_Prem_USD],
							ISNULL(sd.Total_AWAC_Prem_Orig,'0') as Total_AWAC_Prem_Orig,				
							ISNULL(sd.Total_AWAC_Prem_USD,'0') as Total_AWAC_Prem_USD, 
							0.000000000000000 as [Total_No_of_layers],
							0.000000000000000 as [AWAC_Per_Total],
							0.000000000000000 as [Wind_Occ_Limit],
							0.000000000000000 as [Wind_Agg_Limit],
							0.000000000000000 as [Wind_Deductible],
							'0' as [Wind_PD],
							'Uncoded' as [Wind_Zone],
							'0' as [Wind_BI],
							0.000000000000000 as [Wind_Per_ded],
							0.000000000000000 as [Wind_Min_Deductible],
							0.000000000000000 as [Wind_Max_Deductible],
							0.000000000000000 as [Wind_ExchangeRate],
							0.000000000000000 as [ExtraExpense],
							0.000000000000000 as [ExtraExpense_ExchangeRate],
							'0' as [SIR_TRIGGER_TEXT],
							'0' as [AAL_TEXT],
							ISNULL(CAST(pol.SUBAUTOATTACH as BIGINT),'0') AS SUBAUTOATTACH,
							ISNULL(CAST(pol.SUBAUTOPRIMARYLIMIT as BIGINT),'0') AS SUBAUTOPRIMARYLIMIT,
							ISNULL(CAST(pol.SUBPREMOPSATTACH as BIGINT),'0') AS SUBPREMOPSATTACH,
							ISNULL(CAST(pol.SUBPREMOPSPRIMARYLIMIT as BIGINT),'0') AS SUBPREMOPSPRIMARYLIMIT,
							ISNULL(CAST(pol.SUBPRODUCTSATTACH as BIGINT),'0') AS SUBPRODUCTSATTACH,
							ISNULL(CAST(pol.SUBPRODUCTSPRIMARYLIMIT as BIGINT),'0') AS SUBPRODUCTSPRIMARYLIMIT,
							ISNULL(CAST(pol.SUBPOLLUTIONATTACH as BIGINT),'0') AS SUBPOLLUTIONATTACH,
							ISNULL(CAST(pol.SUBPOLLUTIONPRIMARYLIMIT as BIGINT),'0') AS SUBPOLLUTIONPRIMARYLIMIT,
							'D' + sd.PolicyCode AS join_PolicyCode,
							'DS' + sd.PolicyCode as join_SectionCode,
							'DSD' + sd.policycode + COALESCE(sd.PLCY_SD_AREA_3_CD,'') as join_SectionDetailCode,
							@source_key

						FROM  EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL as sd
								INNER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as pol ON sd.policycode = pol.policycode
								LEFT OUTER JOIN EDW_PREPROD.cognos.ATT_RISK_LOC_ST RS_SD ON sd.PLCY_SD_AREA_3_CD = RS_SD.RISK_LOC_ST_CD COLLATE database_default AND RS_SD.END_DATE = '12/31/9999'
								LEFT OUTER JOIN EDW_PREPROD.cognos.ATT_RISK_LOC_CTRY RC_SD ON sd.PLCY_SD_AREA_3_CD = RC_SD.RISK_LOC_CTRY_CD COLLATE database_default AND RC_SD.END_DATE = '12/31/9999'

						WHERE sd.PolicyCode IN (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)


			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------
			--	SECTION DETAIL - LOAD SKELETON POLICY FOR CLAIMS WITH NO EXISTING POLICY IN DRAGON
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------

			INSERT INTO EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL
			select 
			[PolicyCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) ,
			[SectionCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01',
			[SectionDetailCode]					= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001',
			[SectionDetailName]					= 'Liability - Single Section',
			[SectionDetailEndorsementNumber]	= '000',
			[SectionDetailEndorsementStartDate] = CLM.POLICY_EFFECTIVE_DATE,
			[SectionDetailEndorsementEndDate]	= CLM.POLICY_EXPIRATION_DATE,
			[ProductCode]						= upper(left(replace(replace(replace(replace(DRAGON_PRODUCT,' ',''),'/',''),'-',''),'&',''),25)),
			[LOBCode]							= '-9999', -- check
			[PUCCode]							= '-9999',
			[PLCY_SD_RSK_LOC_CD]				= '-9999',
			[PLCY_SD_AREA_2_CD]					= NULL,
			[PLCY_SD_AREA_3_CD]					= NULL,--'-9999',
			[PLCY_SD_GEO_CLASS_CD]				= 'NAMR',
			[ProductGroup_SectionCode]			= '-9999',
			[Kalido_TransactionDateTime]		= CLM.POLICY_EFFECTIVE_DATE,
			[OriginalCurrency]					= 'USD',
			[Aggregate_Liability_Limit]			= 0,
			[Aggregate_Liability_PartOf]		= 0,
			[Aggregate_Liability_Attach]		= ATTACHMENT,
			[Aggregate_Liability_Defense_InOut]	= 0,
			[AGG_Retention]						= 0,
			[Occurrence_Limit]					= PER_CLAIM_LIMIT,
			[Occurrence_PartOf]					= 0,
			[Occurrence_Attachment]				= 0,
			[Occurrence_ExchangeRate]			= '1',
			[Occurrence_Defense_InOut]			= 0,
			[Total_AWAC_Prem_Orig]				= 0,
			[Total_AWAC_Prem_USD]				= 0,
			PLCY_SD_FLG_5						= 'None',
			INDUSTRY_CLASS						= 'Uncoded',
			PLCY_SD_RECUR_FLG					= 'No'
			from SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
			WHERE CLM.subid_EDW LIKE 'CLM%' 

			INSERT INTO EDW_Staging.Dragon.SectionDetail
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
						   ,[SIR_TRIGGER_TEXT]
						   ,[AAL_TEXT]
						   ,[SUBAUTOATTACH]
						   ,[SUBAUTOPRIMARYLIMIT]
						   ,[SUBPREMOPSATTACH]
						   ,[SUBPREMOPSPRIMARYLIMIT]
						   ,[SUBPRODUCTSATTACH]
						   ,[SUBPRODUCTSPRIMARYLIMIT]
						   ,[SUBPOLLUTIONATTACH]
						   ,[SUBPOLLUTIONPRIMARYLIMIT]
						   ,[join_PolicyCode]
						   ,[join_SectionCode]
						   ,[join_SectionDetailCode]
						   ,[source_key])

						SELECT 
							PolicyCode,						
							SectionCode,						
							SectionDetailCode,					
							SectionDetailName,					
							SectionDetailEndorsementNumber,	
							SectionDetailEndorsementStartDate, 
							SectionDetailEndorsementEndDate,	
							ProductCode,						
							LOBCode,							
							PUCCode,							
							'Uncoded' as [PLCY_SD_CAPT],							
							PLCY_SD_RECUR_FLG,				
							PLCY_SD_FLG_5,
							'DARWIN' as [PLCY_SD_FLG_6],							
							PLCY_SD_RSK_LOC_CD,
							PLCY_SD_AREA_2_CD,
							PLCY_SD_AREA_3_CD,
							PLCY_SD_GEO_CLASS_CD,				
							ProductGroup_SectionCode,			
							Kalido_TransactionDateTime,	
							'0' as [CNTNT_VAL],
							'0' as [CNTNT_VAL_USD],
							'0' as [BI_VAL],
							'0' as [BI_VAL_USD],
							'0' as [CAEQ_VAL],
							'0' as [CAEQ_VAL_USD],
							'0' as [FL_TX_WIND_VAL],
							'0' as [FL_TX_WIND_VAL_USD],
							'Uncoded' as [CA_EQ_FLG],
							'Uncoded' as [EQ_FLG],
							'Uncoded' as [FLOOD_FLG],
							'Uncoded' as [DIC_FLG],
							'Uncoded' as [MB_FLG],
							'Uncoded' as [NET_ONLY_FLG],
							'0' as [AWAC_PART_LYR],
							'0' as [FF_COMP_NM],
							'0' as [FF_PLCY_NBR],
							'01/01/1900' as [FF_EFF_DT],
							'01/01/1900' as [FF_EXP_DT],
							'0' as [FF_PER_CLM_AMT],
							'0' as [FF_ANN_AGG],
							'0' as [FF_PREM],
							'0' as [FF_PLCY_FORM],
							'0' as [DAYS_TIL_PREM_DUE],
							'0' as [EXT_RPTNG_PRD],
							OriginalCurrency,					
							ISNULL(Aggregate_Liability_Limit,'0') as Aggregate_Liability_Limit,			
							ISNULL(Aggregate_Liability_PartOf,'0') as Aggregate_Liability_PartOf,		
							ISNULL(Aggregate_Liability_Attach,'0') as Aggregate_Liability_Attach,		
							isnull(Aggregate_Liability_Defense_InOut,'Uncoded') as Aggregate_Liability_Defense_InOut,	
							'0' as Earthquake,
							'0' as AGG_Limits_per_Location_Project,
							isnull(AGG_Retention,'0') as AGG_Retention,		
							'0' as [Aggregate_Liability_Descript_01],
							'0' as [Aggregare_Liability_Descript_02],
							Occurrence_ExchangeRate as [Aggregate_Liability_ExchangeRate],			
							'0' as [AWAC_layer_ALAE],
							'0' as [UL_layer_ALAE],
							'0' as [SIR_layer_ALAE],
							0.000000000000000 as [AOP_Sublimit],
							0.000000000000000 as [AOP_Aggregate_Limit],
							0.000000000000000 as [AOP_Deductible],
							'Uncoded' as [AOP_Deduct_Type],
							0.000000000000000 as [AOP__ExchangeRate],
							'0' as [AOP_PD],
							'Uncoded' as [AOP_Zone],
							'Uncoded' as [AOP_BI],
							0.000000000000000 as [AOP_PER_ded],
							0.000000000000000 as [AOP_Min_Deductible],
							0.000000000000000 as [AOP_Max_Deductible],
							'0' as [Acct_Values_Orig],
							'0' as [Rate_Change],
							0.000000000000000 as [BII_Limit],
							0.000000000000000 as [BII_ExchangeRate],
							0.000000000000000 as [BII_Min],
							0.000000000000000 as [BII_Max],
							0.000000000000000 as [Buildings_Limit],
							0.000000000000000 as [Buildings_Min],
							0.000000000000000 as [Buildings_Max],
							0.000000000000000 as [Buildings_ExchangeRate],
							0.000000000000000 as [CA_EQ_Acct_Values_Orig],
							'0' as [Reason_I_exposed_AWAC_capital],
							0.000000000000000 as [Contents_Limit],
							0.000000000000000 as [Contents_Min],
							0.000000000000000 as [Contents_Max],
							0.000000000000000 as [Contents_ExchangeRate],
							'0' as [Loss_Record_5_year],
							'0' as [Pollution_Code],
							'0' as [Type_of_Count],
							'0' as [Eff_Rate_Chg],
							Industry_Class, 
							'Uncoded' as [Alt_Exp_US],
							'Uncoded' as [Alt_Exp_ROW],
							'0' as [Layer_Number],
							'0' as [Alt_Exposure_base_units],
							0.000000000000000 as [Flood_Occ_Limit],
							0.000000000000000 as [Flood_Agg_Limit],
							0.000000000000000 as [Flood_Deductible],
							0.000000000000000 as [Flood_ExchangeRate],
							'0' as [Flood_PD],
							'Uncoded' as [Flood_Zone],
							'0' as [Flood_BI],
							'0' as [Flood_PER_ded],
							0.000000000000000 as [Flood_Min_Deductible],
							0.000000000000000 as [Flooe_Max_Deductible],
							0.000000000000000 as [FL_TX_Acct_Values_Orig],
							0.000000000000000 as [AAL],
							0.000000000000000 as [FL_TX_ExchangeRate],
							'Uncoded' as [Informational],
							'Uncoded' as [Reinstatement_Type],
							'0' as [Reinstatement_Number],
							'0' as [Informational_ExchangeRate],
							0.000000000000000 as [Machinery_Breakdown_Sublimit],
							0.000000000000000 as [Machinery_Breakdown_Aggregate_Limit],
							0.000000000000000 as [Machinery_Breakdown_Deductible],
							'0' as [Machinery_Breakdown_Deduct_Type],
							'0' as [Machinery_Breakdown_PD],
							'Uncoded' as [Machinery_Breakdown_Zone],
							'0' as [Machinery_Breakdown_BI],
							0.000000000000000 as [Machinery_Breakdown_PER_ded],
							0.000000000000000 as [Machinery_Breakdown_Min_Deductible],
							0.000000000000000 as [Machinery_Breakdown_Max_Deductible],
							0.000000000000000 as [Machinery_Breakdown_ExchangeRate],
							ISNULL(Occurrence_Limit,'0') as Occurrence_Limit,					
							ISNULL(Occurrence_PartOf,'0') as Occurrence_PartOf ,					
							ISNULL(Occurrence_Attachment,'0') as Occurrence_Attachment,				
							Occurrence_ExchangeRate,			
							isnull(Occurrence_Defense_InOut,'Uncoded') as Occurrence_Defense_InOut,			
							0.000000000000000 as [OCC_Limits_per_Location_Project],
							0.000000000000000 as [Flood],
							'0' as [DIC],
							0.000000000000000 as [Premium_100_PER],
							'Uncoded' as [MB],
							0.000000000000000 as [OCC_Retention],
							0.000000000000000 as [AWAC_PER],
							0.000000000000000 as [EO_PER],
							'Uncoded' as [Non_pay_Cancel],
							0.000000000000000 as [DO_PER],
							0.000000000000000 as [Other_PER],
							0.000000000000000 as [Occurrence_Layer_Number],
							PLCY_SD_AREA_3_CD as [Occurrence_Descript_01],					
							'Uncoded' as [Blended_Other_Description],
							'Uncoded' as [Coverage],
							'Uncoded' as [Occurrence_Descript_02],
							'Uncoded' as [Other_Coverage],
							0.000000000000000 as [Deductible_Limit],
							0.000000000000000 as [Deductible_Min],
							0.000000000000000 as [Deductible_Max],
							0.000000000000000 as [Deductible_ExchangeRate],
							0.000000000000000 as [Property_Damage_Acct_Values_Orig],
							'0' as [Average_Rates],
							0.000000000000000 as [Property_Damage_ExchangeRate],
							'0' as [Prem_Adjustment_Frequency],
							0.000000000000000 as [Quake_Occ_Limit],
							0.000000000000000 as [Quake_Agg_Limit],
							0.000000000000000 as [Quake_Deductible],
							0.000000000000000 as [Quake_ExchangeRate],
							'0' as [Quake_PD],
							'Uncoded' as [Quake_Zone],
							'0' as [Quake_BI],
							0.000000000000000 as [Quake_PER_ded],
							0.000000000000000 as [Quake_Min_Deductible],
							0.000000000000000 as [Quake_Max_Deductible],
							0.000000000000000 as [Per_Occurrence_Retention],
							isnull(AGG_Retention,'0') as [Aggregate_Retention],
							0.000000000000000 as [Retention_ExchangeRate],
							'0' as [Retention_Defense_InOut],
							'0' as [RET_Limits_per_Location_Project],
							0.000000000000000 as [Reinsurance_Limit],
							0.000000000000000 as [Reinsurance_Deductible],
							0.000000000000000 as [Reinsurance_ExchangeRate],
							0.000000000000000 as [SelfInsuredRetention_Limit],
							0.000000000000000 as [SIR_Trigger],
							0.000000000000000 as [SIR_ExchangeRate],
							'Uncoded' as [SIR_Descript_01],
							'Uncoded' as [SIR_Descript_02],
							0.000000000000000 as [Aggregate_Sublimit_Amount],
							0.000000000000000 as [Aggregate_Sublimit_ExchangeRate],
							0.000000000000000 as [Aggregate_Sublimit_Part_of],
							0.000000000000000 as [Aggregate_Sublimit_Attachment],
							'0' as [Aggregate_Sublimit_Defense_InOut],
							'0' as [AGG_SUB_Limits_per_Location_Project],
							0.000000000000000 as [Non_Terrorism_Premium_100],
							0.000000000000000 as [AWAC_non_Terrorism_Premium],
							'0' as [Terr_Prem_100],
							0.000000000000000 as [Terr_ExchangeRate],
							0.000000000000000 as [AWAC_Terr_Prem],
							0.000000000000000 as [TIV],
							0.000000000000000 as [TIV_ExchangeRate],
							'0' as [Account_Description],
							0.000000000000000 as [Total_AWAC_G_Lim],
							0.000000000000000 as [Total_100_prem],
							0.000000000000000 as [Gross_Limit_USD],
							0.000000000000000 as [Total_100_Prem_USD],
							ISNULL(Total_AWAC_Prem_Orig,'0') as Total_AWAC_Prem_Orig,				
							ISNULL(Total_AWAC_Prem_USD,'0') as Total_AWAC_Prem_USD, 
							0.000000000000000 as [Total_No_of_layers],
							0.000000000000000 as [AWAC_Per_Total],
							0.000000000000000 as [Wind_Occ_Limit],
							0.000000000000000 as [Wind_Agg_Limit],
							0.000000000000000 as [Wind_Deductible],
							'0' as [Wind_PD],
							'Uncoded' as [Wind_Zone],
							'0' as [Wind_BI],
							0.000000000000000 as [Wind_Per_ded],
							0.000000000000000 as [Wind_Min_Deductible],
							0.000000000000000 as [Wind_Max_Deductible],
							0.000000000000000 as [Wind_ExchangeRate],
							0.000000000000000 as [ExtraExpense],
							0.000000000000000 as [ExtraExpense_ExchangeRate],
							'0' as SIR_TRIGGER_TEXT,
							'0' as AAL_TEXT,
							'0' AS SUBAUTOATTACH,
							'0' AS SUBAUTOPRIMARYLIMIT,
							'0' AS SUBPREMOPSATTACH,
							'0' AS SUBPREMOPSPRIMARYLIMIT,
							'0' AS SUBPRODUCTSATTACH,
							'0' AS SUBPRODUCTSPRIMARYLIMIT,
							'0' AS SUBPOLLUTIONATTACH,
							'0' AS SUBPOLLUTIONPRIMARYLIMIT,
							'D' + PolicyCode AS join_PolicyCode,
							'DS' + PolicyCode as join_SectionCode,
							'DSD' + policycode + COALESCE(PLCY_SD_AREA_3_CD,'') as join_SectionDetailCode,
							@source_key

						FROM  EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL
						WHERE PolicyCode LIKE 'CLM%'

		-- clear fake claims from cognos.att_plcy_sect_det table
        DELETE FROM [EDW_PREPROD].[cognos].[att_plcy_sect_det]
        where source_key = 3 and plcy_cd like 'DCLM%';

		-- clear delta policies from cognos.att_plcy_sect_det table
        DELETE FROM [EDW_PREPROD].[cognos].[att_plcy_sect_det]
        where source_key = 3 and plcy_cd collate database_default in (SELECT DISTINCT 'D' + CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta);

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

