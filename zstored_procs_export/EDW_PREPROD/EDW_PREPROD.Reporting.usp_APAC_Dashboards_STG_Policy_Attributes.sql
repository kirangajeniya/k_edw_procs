-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_APAC_Dashboards_STG_Policy_Attributes

CREATE PROCEDURE Reporting.usp_APAC_Dashboards_STG_Policy_Attributes(
    @refreshType 								AS VARCHAR(20) = 'Incremental', -- {'Incremental', 'Full refresh'}
		@incrementalRelativePeriods AS int = 0,
    @fullRefreshMinYear         AS int = 1900
)
AS

		-- =============================================
		-- Description: 
		-- 				 APAC_Dashboards_STG_Policy_Attributes
		-- 
		-- =============================================

    SET NOCOUNT ON;
		DECLARE 
				@cutOffDate AS DATE = '2999-01-01',
				@maxCREATED_DATE AS DATETIME; -- = (SELECT Max(CREATED_DATE) FROM Reporting.APAC_Dashboards_STG_Policy_Attributes);


		---------------------------------------------------------------
		-- STEP 1) Check and set run variables
		---------------------------------------------------------------
    IF (UPPER(@refreshType) = 'INCREMENTAL' AND @incrementalRelativePeriods BETWEEN -60 AND 0)
				BEGIN 
						SET @refreshType = 'Incremental';
						IF @incrementalRelativePeriods = 0 SET @incrementalRelativePeriods = -1;     -- default current plus previous closed (GWP, Claims may trim down to 0 but not worth it here)
						SET @cutOffDate = (
								SELECT CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
								FROM (SELECT CloseDate, LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END) x
								WHERE GETDATE() <= DATEADD(DAY, 2, CloseDate) -- (+2 day buffer to clear monthend)
						);
            PRINT 'Incremental load, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
				END
						
		ELSE IF UPPER(@refreshType) = 'FULL REFRESH'
				BEGIN
						SET @refreshType = 'Full refresh';
						SET @cutOffDate = DATEFROMPARTS( @fullRefreshMinYear, 1, 1 );
            PRINT 'Full refresh. Truncate, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
				END
		
		ELSE
				BEGIN
            PRINT 'BAD PARAMETERS - @refreshType: ' + @refreshType + ' {Incremental/Full refresh}; @incrementalRelativePeriods: ' + cast(@incrementalRelativePeriods AS varchar(20));
						RETURN
				END;
		---------------------------------------------------------------

				
				
				
				
		-------------------------------------------
		-- STEP 2) Extract lists of UPDATES/INSERTS
		-------------------------------------------

				-- 0) First collect any Binder Master policy data for comparison
				CREATE TABLE #Binder_Master_Policies (
						[policynumber] 						[varchar](255) NULL,
						[PolicyType] 							[varchar](255) NULL,
						[calculatedmasterpolicy] 	[varchar](255) NULL
				);
				
				INSERT INTO #Binder_Master_Policies

				/* Refactored build. Matches 100%. Check again
								SELECT
										LOOKUP_BINDER.policynumber, 
                    MIN(COALESCE(PLCY_NBR, 'Uncoded')) AS calculatedmasterpolicy,
										MIN(LOOKUP_BINDER.PolicyType) AS PolicyType
										--MIN(LOOKUP_BINDER.masterpolicy) AS masterpolicy
								FROM (
			
														SELECT
																MAX( CASE WHEN MasterPolicy = '' THEN PolicyNumber ELSE MasterPolicy END) AS calculatedmasterpolicy, 														
																policynumber,
																PolicyType, 
																MAX(masterpolicy) AS masterpolicy 
														FROM
																EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS BinderGenius 
														GROUP BY 
																policynumber,
																PolicyType
														
												UNION ALL
														
														SELECT
																CASE WHEN MasterPolicy = '' THEN PolicyNumber ELSE MasterPolicy END AS CalculatedMasterPolicy, 
																PolicyNumber,
																PolicyType, 
																MasterPolicy 
														FROM
																EDW_PREPROD.dbo.LOOKUP_BINDER_OB MainOB
														
												UNION ALL
														
														SELECT
																CASE WHEN LTRIM(MasterPolicy) = 'N/A' THEN PolicyNumber ELSE MasterPolicy END AS CalculatedMasterPolicy, 
																PolicyNumber,
																PolicyType, 
																CASE WHEN LTRIM(MasterPolicy) = 'N/A' THEN '' ELSE MasterPolicy END AS MasterPolicy
														FROM
																EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE WebsureBinder

										) LOOKUP_BINDER (calculatedmasterpolicy, PolicyNumber, policytype, masterpolicy) --, yoa, bordereaufrequency, masterepi, Source, EPI_CCY)
												
												INNER JOIN 
										EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
												ON CalculatedMasterPolicy = mpd.PLCY_NBR 
												AND mpd.BE_ID = mpd.PLCY_SECT_DET

                  GROUP BY
                      LOOKUP_BINDER.policynumber
				*/
				SELECT
						BINDER.policynumber AS policynumber,
						MIN(BINDER.PolicyType) AS PolicyType, 
						--MIN(BINDER.masterpolicy) AS masterpolicy,
						MIN(BINDER.calculatedmasterpolicy) AS calculatedmasterpolicy
				FROM (
						SELECT
								COALESCE(PLCY_NBR, 'Uncoded') AS calculatedmasterpolicy, 
								PolicyNumber AS policynumber,
								PolicyType, 
								masterpolicy AS masterpolicy
						FROM (
								SELECT
										LOOKUP_BINDER.policynumber, 
										LOOKUP_BINDER.PolicyType,
										LOOKUP_BINDER.masterpolicy,
										MIN(PLCY_SECT_DET) OVER( PARTITION BY PLCY_NBR ) AS min_PLCY_SECT_DET,
										PLCY_NBR, 
										BE_ID
								FROM (
												
														SELECT
																MAX( CASE WHEN MasterPolicy = '' THEN PolicyNumber ELSE MasterPolicy END) AS calculatedmasterpolicy, 														
																policynumber,
																PolicyType, 
																MAX(masterpolicy) AS masterpolicy 
														FROM
																EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS BinderGenius 
														GROUP BY 
																policynumber,
																PolicyType
														
												UNION ALL
														
														SELECT
																CASE WHEN MasterPolicy = '' THEN PolicyNumber ELSE MasterPolicy END AS CalculatedMasterPolicy, 
																PolicyNumber,
																PolicyType, 
																MasterPolicy 
														FROM
																EDW_PREPROD.dbo.LOOKUP_BINDER_OB MainOB
														
												UNION ALL
														
														SELECT
																CASE WHEN LTRIM(MasterPolicy) = 'N/A' THEN PolicyNumber ELSE MasterPolicy END AS CalculatedMasterPolicy, 
																PolicyNumber,
																PolicyType, 
																CASE WHEN LTRIM(MasterPolicy) = 'N/A' THEN '' ELSE MasterPolicy END AS MasterPolicy
														FROM
																EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE WebsureBinder

										) LOOKUP_BINDER (calculatedmasterpolicy, PolicyNumber, policytype, masterpolicy) --, yoa, bordereaufrequency, masterepi, Source, EPI_CCY)
												
												INNER JOIN 
										EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
												ON CalculatedMasterPolicy = mpd.PLCY_NBR 
												AND mpd.BE_ID = mpd.PLCY_SECT_DET
								) BINDER_MPD_Source_CTE 
						WHERE 
								COALESCE(min_PLCY_SECT_DET, '-9999') = COALESCE(BE_ID, '-9999')
				) BINDER 
				GROUP BY 
						BINDER.policynumber
				;
				
				

				-- 1) *UPDATES* (DELETE, INSERT) Existing Policy_Attribute entries with any detectable changes (multiple source tables)
				-- 		*ONLY* applicable to incremental refresh
				SET @maxCREATED_DATE = (SELECT Max(CREATED_DATE) FROM Reporting.APAC_Dashboards_STG_Policy_Attributes);
				DROP TABLE IF EXISTS #APAC_Dashboards_UPDATES;
				CREATE TABLE #APAC_Dashboards_UPDATES (BE_ID VARCHAR(255) COLLATE Latin1_General_CI_AI);
				
				IF @refreshType = 'Incremental'
				BEGIN
						INSERT INTO #APAC_Dashboards_UPDATES
						SELECT BE_ID
						FROM Reporting.APAC_Dashboards_STG_Policy_Attributes    pa
						WHERE 
								pa.BE_ID In (	-- base mp changes
										SELECT mp.old_be_id     COLLATE Latin1_General_CI_AI  AS BE_ID
										FROM EDW_PREPROD.cognos.map_policy     mp WITH (NOLOCK)
										WHERE mp.start_date >= @maxCREATED_DATE
								)

								OR pa.Policy_Section_Detail_Code In (	-- Section Detail changes (of > 12M records, 72k do not match mpd on BE_ID, while 22k not match on plcy_sect_det_cd)
										SELECT plcy_sect_det_cd   COLLATE Latin1_General_CI_AI 
										FROM cognos.att_plcy_sect_det
										WHERE start_date >= @maxCREATED_DATE
								) 

								OR pa.Assured_Code In (	-- Assured specific changes (name, NAIC etc)
										SELECT assrd_cd   COLLATE Latin1_General_CI_AI 
										FROM cognos.att_assrd
										WHERE start_date >= @maxCREATED_DATE
								)

								OR pa.Broker_Code In ( -- Broker specific changes (XXX Broker Group?)
										SELECT brkr_cd    COLLATE Latin1_General_CI_AI 
										FROM cognos.att_brkr
										WHERE start_date >= @maxCREATED_DATE
								)

								--OR BE_ID In (     -- too slow, many changes, catches some missed above. XXX Investigate.
								--    SELECT BE_ID
									--  FROM dbo.MAP_POLICY_DIRECT    mpd WITH (NOLOCK)
									--  WHERE LAST_UPDT_DT >= @maxCREATED_DATE
								--)
								
								OR EXISTS ( -- scan for binder changes (painful but only 40k records)
										SELECT 1 
										FROM #Binder_Master_Policies 			bmp
										WHERE pa.Policy_Number = bmp.policynumber    COLLATE Latin1_General_CI_AI 
										AND (
												COALESCE(pa.Master_Policy_Calculated, '') <> bmp.calculatedmasterpolicy    COLLATE Latin1_General_CI_AI 
												OR pa.Master_Policy_Agreement_Type <> PolicyType    COLLATE Latin1_General_CI_AI 
										)									
								)
								
						-- OPTION (RECOMPILE);
						
						PRINT '  Updates: ' + FORMAT(@@ROWCOUNT, '#,0') + ' BE_IDs';
				END


				-----------


				-- 2a) *INSERTS* 		new UW/Claims BE_ID entries not already present in Policy_Attributes *NEW entries, no delete* 	-- 2s --
				DROP TABLE IF EXISTS #APAC_Dashboards_INSERTS;
				CREATE TABLE #APAC_Dashboards_INSERTS (BE_ID VARCHAR(255) COLLATE Latin1_General_CI_AI);
				
				INSERT INTO #APAC_Dashboards_INSERTS 
				SELECT u.BE_ID COLLATE Latin1_General_CI_AI 
				FROM (
						SELECT Underwriting___DIRECT_MSTR_PLCY_OID  AS BE_ID		FROM Reporting.APAC_Dashboards_STG_GWP		WHERE Accounting_Period_Date >= @cutOffDate	 	GROUP BY Underwriting___DIRECT_MSTR_PLCY_OID
								UNION
						SELECT Claims___DIRECT_MSTR_PLCY_OID        AS BE_ID 		FROM Reporting.APAC_Dashboards_STG_Claims	WHERE Accounting_Period_Date >= @cutOffDate		GROUP BY Claims___DIRECT_MSTR_PLCY_OID
				) u
				WHERE 
						@refreshType = 'Full refresh' 
						OR u.BE_ID Not In (SELECT BE_ID FROM Reporting.APAC_Dashboards_STG_Policy_Attributes)
				OPTION (RECOMPILE) 
        PRINT '  Premium,Claims new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' OIDs';


				-----------


				-- 2b) *INSERTS* 		new BINDER Master/Declarations not yet present
				INSERT INTO #APAC_Dashboards_INSERTS 
				SELECT mpd.BE_ID COLLATE Latin1_General_CI_AI 
				FROM
						#Binder_Master_Policies 			bmp

								INNER JOIN
						EDW_PREPROD.dbo.MAP_POLICY_DIRECT   mpd
								ON bmp.policynumber     COLLATE Latin1_General_CI_AI = mpd.PLCY_NBR
								AND COALESCE(PLCY_SECT_DET, '-9999') = COALESCE(BE_ID, '-9999')
				WHERE 
						@refreshType = 'Full refresh' 
						OR bmp.policynumber     COLLATE Latin1_General_CI_AI Not In (SELECT Policy_Number FROM Reporting.APAC_Dashboards_STG_Policy_Attributes)

				OPTION (RECOMPILE);
        PRINT '  Binder new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' BE_IDs';
				;
				
		---------------------------------------------------------------





		BEGIN TRY
				BEGIN TRANSACTION;		

						---------------------------------------------------------------
						-- STEP 3) DELETE / TRUNCATE records to be replaced
						---------------------------------------------------------------
						IF @refreshType = 'Incremental' 	-- list of BE_IDs to be DELETED
								BEGIN
										DELETE FROM Reporting.APAC_Dashboards_STG_Policy_Attributes
										WHERE BE_ID IN ( SELECT BE_ID FROM #APAC_Dashboards_UPDATES )
 										PRINT 'Incremental delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';
								END
										
						ELSE IF @refreshType = 'Full refresh'
								BEGIN
										TRUNCATE TABLE Reporting.APAC_Dashboards_STG_Policy_Attributes;
										PRINT 'Full refresh. Truncate. Load all BE_IDs for GWP, Claims, Earnings';
								END;
						---------------------------------------------------------------





						---------------------------------------------------------------
						-- STEP 4) Main Build
						---------------------------------------------------------------

						-- =============================================
						-- Description:	
						-- =============================================

						-- polcnt	SD_cnt	records
						-- 402,096	704,068	704,093     in 3m12
						INSERT INTO Reporting.APAC_Dashboards_STG_Policy_Attributes
								(
										BE_ID,
										Policy_Number,
										Policy_Section_Detail_Code,
										Master_Policy_Calculated,
										Master_Policy_Agreement_Type,									
										Policy_Source,
										Branch,
										Branch_Group,
										Product_Code,
										Product,
										Renewal_Business_Description,
										Policy_is_Renewable,
										Assumed_Direct_Flag,
										PL_Primary_Excess_Flag,
										Lead_Follow,
										ADR_Level,
										Product_Department_Name,
										LOB_Code,
										LOB,
										Policy_Renewal_of,
										Policy_Status,
										Underwriting_Year,
										Inception_Date,
										Expiry_Date,
										Assured_Code,
										Assured_Legal_Name,
										Assured_Country,
										Reassured_Legal_Name,
										-- Section_Detail_Name,
										
										AWAC___Total,
										Occurrence_Attachment__USD_,
										Occurrence_Limit__USD_,
										Total_AWAC_Gross_Limit,
										Gross_Limit_TSI__USD_,
										Total_Insured_Value__Original_,
										Aggregate_Liability_Limit__USD_,
										Aggregate_Liability_Attachment__USD_,
										AW_TSI_PML__USD_,
										PML_100___USD_,
										
										Risk_Location_Country,
										Reassured_Country,
										Underwriter_Name,
										Assured_NAIC_Sector,
										Assured_NAIC_Subsector,
										Assured_NAIC_Industry,
										Assured_NAIC_Industry_Group,
										PUC_Code,
										PUC,
										Broker_Code,
										Broker_Legal_Name,
										Broker_Group,
										Distribution_Channel__AAO_,
										CREATED_DATE
								)
								
						SELECT
								BE_ID,
								Policy_Number,
								Policy_Section_Detail_Code,
								Master_Policy_Calculated,
								Master_Policy_Agreement_Type,									
								Policy_Source,
								Branch,
								Branch_Group,
								Product_Code,
								Product,
								Renewal_Business_Description,
								Policy_is_Renewable,
								Assumed_Direct_Flag,
								PL_Primary_Excess_Flag,
								Lead_Follow,
								ADR_Level,
								Product_Department_Name,
								LOB_Code,
								LOB,
								Policy_Renewal_of,
								Policy_Status,
								Underwriting_Year,
								Inception_Date,
								Expiry_Date,
								Assured_Code,
								Assured_Legal_Name,
								Assured_Country,
								Reassured_Legal_Name,
								-- Section_Detail_Name,
								
								MAX(AWAC___Total)                           AS AWAC___Total,
								MAX(Occurrence_Attachment__USD_)            AS Occurrence_Attachment__USD_,
								MAX(Occurrence_Limit__USD_)                 AS Occurrence_Limit__USD_,
								MAX(Total_AWAC_Gross_Limit)                 AS Total_AWAC_Gross_Limit,
								MAX(Gross_Limit_TSI__USD_)                  AS Gross_Limit_TSI__USD_,
								MAX(Total_Insured_Value__Original_)         AS Total_Insured_Value__Original_,
								MAX(Aggregate_Liability_Limit__USD_)        AS Aggregate_Liability_Limit__USD_,
								MAX(Aggregate_Liability_Attachment__USD_)   AS Aggregate_Liability_Attachment__USD_,
								MAX(AW_TSI_PML__USD_)                       AS AW_TSI_PML__USD_,
								MAX(PML_100___USD_)                         AS PML_100___USD_,
								
								Risk_Location_Country,
								Reassured_Country,
								MAX(Underwriter_Name)    AS Underwriter_Name,
								Assured_NAIC_Sector,
								Assured_NAIC_Subsector,
								Assured_NAIC_Industry,
								Assured_NAIC_Industry_Group,
								MAX(PUC_Code)   AS PUC_Code,
								MAX(PUC)        AS PUC,
								Broker_Code,
								Broker_Legal_Name,
								Broker_Group,
								Distribution_Channel__AAO_,
								GETDATE() AS CREATED_DATE
								
						FROM
								(
								SELECT
										POLICY_DIRECT0.BE_ID 												AS BE_ID, 
										POLICY_DIRECT0.PLCY_NBR 										AS Policy_Number, 
										ATT_PLCY_SECT_DET_DIRECT4.PLCY_SECT_DET_CD 	AS Policy_Section_Detail_Code, 
										BINDER1.calculatedmasterpolicy              AS Master_Policy_Calculated,
										COALESCE(BINDER1.PolicyType, 'Open Market') AS Master_Policy_Agreement_Type,	
										POLICY_DIRECT0.policy_source                AS Policy_Source, 
										BRANCH_POLICY.TXN_BRCH_NAME                 AS Branch,
										POLICY_DIRECT0.BRCH_GRP_NAME								AS Branch_Group, 
										POLICY_DIRECT0.PROD_CD                      AS Product_Code, 
										POLICY_DIRECT0.PROD_NAME                    AS Product, 
										POLICY_DIRECT0.RENEW_BUS_NAME               AS Renewal_Business_Description, 
										LOOKUP_POLICY_ADDITIONAL_DETAILS.IsRenewable		AS Policy_is_Renewable, 
										POLICY_DIRECT0.ASSMD_DIRECT_NAME                AS Assumed_Direct_Flag, 
										CASE ATT_PLCY_SECT_DET_DIRECT4.PLCY_SD_CAPT
												WHEN 'No' THEN 'Excess'
												WHEN 'Yes' THEN 'Primary/Lead'
												ELSE ATT_PLCY_SECT_DET_DIRECT4.PLCY_SD_CAPT
										END 
											AS PL_Primary_Excess_Flag, 
										LOOKUP_POLICY_ADDITIONAL_DETAILS.LEAD_FOLLOW_FLAG          AS Lead_Follow, 
										ATT_PLCY_DIRECT.ADR_LEVEL                                  AS ADR_Level, 
										LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Department Name]     AS Product_Department_Name, 
										LOOKUP_PRODUCT_DEPT_LOB_PLCY.[LOB Code]                    AS LOB_Code, 
										LOOKUP_PRODUCT_DEPT_LOB_PLCY.LOB                           AS LOB, 
										POLICY_DIRECT0.PLCY_RENEW_OF                               AS Policy_Renewal_of, 
										POLICY_DIRECT0.PLCY_STAT_NAME                              AS Policy_Status, 
										CASE WHEN ISNUMERIC(POLICY_DIRECT0.UW__1) = 1 THEN CAST(POLICY_DIRECT0.UW__1 AS INT) END   AS Underwriting_Year, 
										ATT_PLCY_DIRECT.INCEPT__1                                  AS Inception_Date, 
										ATT_PLCY_DIRECT.EXP__1                                     AS Expiry_Date, 
										LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Code					 AS Assured_Code,
										LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Legal_Name    AS Assured_Legal_Name, 
										LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Country       AS Assured_Country, 
										POLICY_DIRECT0.REASSRD_LEGAL_NM                          	 AS Reassured_Legal_Name, 
										-- ATT_PLCY_SECT_DET_DIRECT4.BE_NAME                       AS Section_Detail_Name, 

										CASE 
												WHEN 
														COALESCE(
																ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT_TOTAL, 
																'0') > '0'
														THEN
																ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT_TOTAL
												ELSE 
														
														CASE 
																WHEN ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT > 0 THEN ATT_PLCY_SECT_DET_DIRECT4.AWAC_PCT
																WHEN ATT_PLCY_SECT_DET_DIRECT4.OCC_PART_OF > 0 THEN ROUND((CAST(ATT_PLCY_SECT_DET_DIRECT4.OCC_LIMIT AS DOUBLE PRECISION) / NULLIF(ATT_PLCY_SECT_DET_DIRECT4.OCC_PART_OF, 0)) * 100, 2)
																WHEN ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_PART_OF > 0 THEN ROUND((CAST(ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_LIMIT AS DOUBLE PRECISION) / NULLIF(ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_PART_OF, 0)) * 100, 2)
																ELSE 100.00
														END
										END 
											AS AWAC___Total, 
										ATT_PLCY_SECT_DET_DIRECT4.OCC_ATTACH * ATT_PLCY_SECT_DET_DIRECT4.OCC_EXCH_RT       				AS Occurrence_Attachment__USD_, 
										ATT_PLCY_SECT_DET_DIRECT4.OCC_LIMIT * ATT_PLCY_SECT_DET_DIRECT4.OCC_EXCH_RT               AS Occurrence_Limit__USD_, 
										ATT_PLCY_SECT_DET_DIRECT4.TOTAL_AWAC_G_LIM                                  							AS Total_AWAC_Gross_Limit, 
										ATT_PLCY_SECT_DET_DIRECT4.GROSS_LIMIT_USD                                                 AS Gross_Limit_TSI__USD_,
										ATT_PLCY_SECT_DET_DIRECT4.TIV                                                             AS Total_Insured_Value__Original_,
										ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_LIMIT * ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_EXCH_RT     AS Aggregate_Liability_Limit__USD_, 
										ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_ATTACH * ATT_PLCY_SECT_DET_DIRECT4.AGG_LIAB_EXCH_RT    AS Aggregate_Liability_Attachment__USD_, 
										COALESCE( LOOKUP_PML.AWTSIUSD, 0.00)                                                      AS AW_TSI_PML__USD_, 
										COALESCE( LOOKUP_PML.PMLAmountUSD, 0.00)                                                  AS PML_100___USD_, 
										
										POLICY_DIRECT0.RISK_LOC_CTRY_NAME                     AS Risk_Location_Country, 
										POLICY_DIRECT0.REASSRD_CTRY                           AS Reassured_Country, 
										POLICY_DIRECT0.UW_NAME                                AS Underwriter_Name, 
										NAIC_2007_Assured.Sector                              AS Assured_NAIC_Sector, 
										NAIC_2007_Assured.Subsector                           AS Assured_NAIC_Subsector, 
										NAIC_2007_Assured.Industry                            AS Assured_NAIC_Industry, 
										NAIC_2007_Assured.Industry_Group                      AS Assured_NAIC_Industry_Group, 
										POLICY_DIRECT0.PLCY_PUC_CD                            AS PUC_Code, 
										POLICY_DIRECT0.PLCY_PUC_NAME                          AS PUC,
										
										BROKER_policy_ATT_BRKR_EDW.BRKR_CD                        AS Broker_Code, 
										LTRIM(RTRIM(BROKER_policy_ATT_BRKR_EDW.BRKR_LEGAL_NM))    AS Broker_Legal_Name, 
										POLICY_DIRECT0.BRKRGRP_NAME                                AS Broker_Group, 
										CASE 
												WHEN BRANCH_POLICY.TXN_BRCH_NAME IN ('AWAC Hong Kong', 'AWAC Hong Kong Astra')
														THEN CASE 
																WHEN POLICY_DIRECT0.ASSMD_DIRECT_NAME = 'Assumed' THEN 'RI Inwards'
																WHEN SUBSTRING(LTRIM(RTRIM(BROKER_policy_ATT_BRKR_EDW.BRKR_LEGAL_NM)), 1, 3) = 'IRD' THEN 'Network Servicing'
																WHEN POLICY_DIRECT0.policy_source = 'GENIUS' 
																AND LU_PolicyNotes_ServicingPolicy.PolicyNumber Is Not Null
																		THEN 'Network Servicing'
																WHEN COALESCE(MAP_AAO_BROKER_TYPE.BrokerTypeCode, '') = '' 
																AND POLICY_DIRECT0.policy_source = 'GENIUS'
																		THEN 'HK International Brokers'
																ELSE 
																		GD8__Distribution.[Channel-HK]
														END
														
												WHEN BRANCH_POLICY.TXN_BRCH_NAME IN ('AWAC Singapore', 'AWAC Singapore Astra', 'AWAC Singapore Lloyds')
														THEN CASE 
																WHEN POLICY_DIRECT0.ASSMD_DIRECT_NAME = 'Assumed' 		THEN 'RI Inwards'
																WHEN SUBSTRING(POLICY_DIRECT0.PLCY_NBR, 1, 1) = 'V' 	THEN 'Network Servicing'
																WHEN POLICY_DIRECT0.policy_source = 'GENIUS' 
																AND LU_PolicyNotes_ServicingPolicy.PolicyNumber Is Not Null
																		THEN 'Network Servicing'
																WHEN COALESCE(MAP_AAO_BROKER_TYPE.BrokerTypeCode, '') = '' 
																AND POLICY_DIRECT0.policy_source = 'GENIUS'
																		THEN 'SG Broker'
																ELSE 
																		GD8__Distribution.[Channel-SG]
														END
												ELSE ''
										END 
											AS Distribution_Channel__AAO_,
											 
										GETDATE() AS CREATED_DATE
										
								FROM
										EDW_PREPROD.dbo.MAP_POLICY_DIRECT				POLICY_DIRECT0

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.ATT_BRKR_EDW 						BROKER_policy_ATT_BRKR_EDW
												ON POLICY_DIRECT0.BRKR = BROKER_policy_ATT_BRKR_EDW.BE_ID
												AND NOT (BROKER_policy_ATT_BRKR_EDW.BE_ID LIKE 'RI_%')			

														LEFT OUTER JOIN
												EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE 				MAP_AAO_BROKER_TYPE
														ON BROKER_policy_ATT_BRKR_EDW.BRKR_CD = MAP_AAO_BROKER_TYPE.CompanyCode

																LEFT OUTER JOIN
														[DM_DataStandard].DBO.[DirectGD8Mapping]				GD8__Distribution
																ON MAP_AAO_BROKER_TYPE.BrokerTypeCode = GD8__Distribution.Broker_Type_Code

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.ATT_PLCY_EDW 				ATT_PLCY_DIRECT
												ON POLICY_DIRECT0.MSTR_PLCY_CD = ATT_PLCY_DIRECT.MSTR_PLCY_CD

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW					ATT_PLCY_SECT_DET_DIRECT4
												ON POLICY_DIRECT0.PLCY_SECT_DET = ATT_PLCY_SECT_DET_DIRECT4.BE_ID

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.VW_BRANCH 			BRANCH_POLICY
												ON POLICY_DIRECT0.BRANCH_CD = BRANCH_POLICY.TXN_BRCH_CD

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.LOOKUP_POLICY_NOTES   		LU_PolicyNotes_ServicingPolicy 
												ON POLICY_DIRECT0.PLCY_NBR = LU_PolicyNotes_ServicingPolicy.PolicyNumber
												AND Code = '|ALL|'
												AND Code_Group = 'Group To Policy' 
												AND Note Like '%|GRS Type of Policy>|Servicing Policy|<GRS Type of Policy|%'

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS 			LOOKUP_POLICY_ADDITIONAL_DETAILS
												ON LOOKUP_POLICY_ADDITIONAL_DETAILS.PolicyNumber = POLICY_DIRECT0.PLCY_NBR

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.LOOKUP_POLICY_ASSURED_ADDRESS 			LOOKUP_POLICY_ASSURED_ADDRESS_Policy
												ON LOOKUP_POLICY_ASSURED_ADDRESS_Policy.Assured_Code = POLICY_DIRECT0.ASSRD_CD

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.VW_PRODUCT_DEPT_LOB 			LOOKUP_PRODUCT_DEPT_LOB_PLCY
												ON POLICY_DIRECT0.PLCY_PROD_GRP_CD   	= LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Group Code] 
												AND POLICY_DIRECT0.PLCY_PROD_DEPT_CD 	= LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Department Code]
												AND POLICY_DIRECT0.PLCY_LOB_CD				= LOOKUP_PRODUCT_DEPT_LOB_PLCY.[LOB Code]

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.NAIC_2007 				NAIC_2007_Assured
												ON POLICY_DIRECT0.ASSRD_NAIC = NAIC_2007_Assured.NAIC_Code

    										LEFT OUTER JOIN
										#Binder_Master_Policies			BINDER1
												ON POLICY_DIRECT0.PLCY_NBR = BINDER1.policynumber 	COLLATE Latin1_General_CI_AI

    										LEFT OUTER JOIN
										EDW_PREPROD.dbo.LOOKUP_PML 				LOOKUP_PML
												ON POLICY_DIRECT0.PLCY_CD 				= LOOKUP_PML.PolicyCode 
												AND POLICY_DIRECT0.MSTR_PLCY_CD_2 = LOOKUP_PML.SectionDetailCode 
																																				
								WHERE
										-- Incremental
										POLICY_DIRECT0.BE_ID IN ( 
												SELECT BE_ID FROM #APAC_Dashboards_UPDATES
														UNION
                        SELECT BE_ID FROM #APAC_Dashboards_INSERTS
                    )

		
										
								) D1 
						GROUP BY 
								BE_ID,
								Policy_Number,
								Policy_Section_Detail_Code,
								Master_Policy_Calculated,
								Master_Policy_Agreement_Type,									
								Policy_Source,
								Branch,
								Branch_Group,
								Product_Code,
								Product,
								Renewal_Business_Description,
								Policy_is_Renewable,
								Assumed_Direct_Flag,
								PL_Primary_Excess_Flag,
								Lead_Follow,
								ADR_Level,
								Product_Department_Name,
								LOB_Code,
								LOB,
								Policy_Renewal_of,
								Policy_Status,
								Underwriting_Year,
								Inception_Date,
								Expiry_Date,
								Assured_Code,
								Assured_Legal_Name,
								Assured_Country,
								Reassured_Legal_Name,
								-- Section_Detail_Name,
								
								Risk_Location_Country,
								Reassured_Country,

								Assured_NAIC_Sector,
								Assured_NAIC_Subsector,
								Assured_NAIC_Industry,
								Assured_NAIC_Industry_Group,

								Broker_Code,
								Broker_Legal_Name,
								Broker_Group,
								Distribution_Channel__AAO_
										
						ORDER BY
								BE_ID,
								Policy_Number,
								Policy_Section_Detail_Code
						;




						-- =============================================
						-- End of custom code
						-- =============================================

        PRINT @refreshType + ' load completed: ' +  FORMAT(@@ROWCOUNT, '#,0') + ' rows inserted';
				COMMIT TRANSACTION; 
		END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        THROW;
    END CATCH;


		-- Final tidy up CCI
    IF @refreshType = 'Full refresh'
				ALTER INDEX IDX_APAC_Dashboards_Policy_Attributes_CCI ON Reporting.APAC_Dashboards_STG_Policy_Attributes REBUILD;
		ELSE
				ALTER INDEX IDX_APAC_Dashboards_Policy_Attributes_CCI ON Reporting.APAC_Dashboards_STG_Policy_Attributes REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD

