-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Get_Genius_Earnings_Data



CREATE Procedure [dbo].[usp_Get_Genius_Earnings_Data]
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: [usp_Get_Genius_Earning_Data]
* Description: Gets the UnEarned Premium 
* Input Parameters:	None
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.[usp_Get_Genius_Earning_Data] @AsAtDate = 201001
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 04/06/16	MAS					1.00			Initial Script
* 07/13/16  Masha Shtaveman     1.01			Add SWSBDA to the list of included profit centers for NA QS
* 07/21/16  Masha Shtaveman		1.02            Add [Inward_Risk_Limit_Amount]
* 08/03/17 MAS					1.03			All P1 and IM UPR will stop after 5/1/2017 - Inward Risk Effective date filter added
* 11/15/2017 MAS				2.01			2017 Global Market's Property XOL Renewal
* 07/23/2019 MAS				2.02			Exclude FSL/TRR  TransactionREVCD NOT in ('FSL', 'TRR')
* 11/12/2019 MAS				2.03			LBRU branch added for OpebBox
* 11/17/2020 MAS				2.04			Replace [Max Occurrence Limit (USD)] with PSD.OCC_LIMIT for Inward_Risk_Limit_Amount
* 10/27/2021 MAS								Added LOB 'C6H','C6V' for the Cyber XOL for Genius
* 06/10/2022   Brent Dej                                                Earned Premium Project UPR Disable: All P1 and CD as of June 2022 billing period, deploy as Hotfix
* 01/04/2023 MAS					SD-215581       Added Effective Date condition for C2E
* 02/16/2023 MAS					Disable C2E: Cyber Treaty UNION commented out
* 10/01/2024 MAS					SD-301237   - Add CD (LOB CDCA, CDCP)  for Open Box (Onshore Construction XOL) 
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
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
	--Declare Variables
	Declare @AsAtDateDt DateTime
	Declare @PrevDate Int
	Declare @AsAtDatestr Varchar(8)
	Declare @Acc_Date_Str Varchar(8)
	Declare @Acc_Date_Dt DateTime
	Declare @Acc_Date DateTime
	Declare @Acc_Date_Filter Varchar(6)
	Declare @AsAtDate Int

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	--use Earning Control Table to get current booking period
	--same logic used to pick up allocations
	;
	With CTE as
		( SELECT [BookingPeriod],
			[AccountingPeriodStartDate],
			[AccountingPeriodEndDate],
			ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [AccountingPeriodStartDate] DeSc ) as RowNumb
		FROM 	ETL.[Procede].[OutwardBridge_EarningsControl]
		 )
	SELECT @AsAtDate = Convert([numeric](8, 0),	Convert(Varchar(4),YEAR(DateAdd( dd , 1, [AccountingPeriodEndDate]))) +  Right('0' + Convert(Varchar(2),MONTH(DateAdd( dd , 1, [AccountingPeriodEndDate]))),2)	)	
	FROM CTE WHERE RowNumb=1


BEGIN TRY
	BEGIN TRANSACTION
    --2017 Global Market's Property XOL Renewal					
    SELECT CONVERT(VARCHAR(30), [TransactionInsurerCode]) Inward_Risk_Corp_ID,
           CONVERT(VARCHAR(24), [Policy Number]) AS Inward_Risk_ID,
           CONVERT(NUMERIC(4, 0), YEAR([Inception Date])) Inward_Risk_UW_Year,
           CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Inception Date], 112)) Inward_Risk_EffectiveDate,
           CONVERT(
                      VARCHAR(8),
                      CASE -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
                          WHEN YEAR([Expiry Date]) > 2099 THEN
                              CONVERT(NUMERIC(8, 0), '2099' + SUBSTRING(CONVERT(VARCHAR(15), [Expiry Date], 112), 5, 4))
                          ELSE
                              CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112))
                      END
                  ) Inward_Risk_ExpDate,
           CONVERT(VARCHAR(50), EP.[Product Department Code]) Product_Line_Code,
           CONVERT(VARCHAR(50), ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP')) Coverage_Line_Code,
           CONVERT(VARCHAR(50), 'NOMAP') Coverage_Sub_Line_Code,
           CONVERT(VARCHAR(10), [OriginalCurrencyCode]) Currency_Code,
           CONVERT(VARCHAR(50), MPD.RISK_LOC_ST_NAME) Risk_Location_State_Nane,
           CONVERT(VARCHAR(50), '-999') Risk_Location_State,
           CONVERT(   VARCHAR(30),
                      CASE
                          WHEN [RiskLocationStateCode] = 'Not classified at this level' THEN
                              '-9999'
                          ELSE
                              [RiskLocationStateCode]
                      END
                  ) Risk_Location_State_Code,
           CONVERT(VARCHAR(50), UPPER([Assured State])) ASSRD_ST,
           CONVERT(VARCHAR(10), UPPER([PolicySource])) Transaction_Source,
           SUM([Earned Premium (Original)]) Amount,
           CONVERT([NUMERIC](8, 0), REPLACE([AccountingPeriod], '/', '')) AccountingPeriod,
           CONVERT(VARCHAR(100), RTRIM(EP.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig,
           CONVERT(VARCHAR(100),
                   RTRIM(   CASE
                                WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' THEN
                                    REPLACE(EP.REINSDESIGNATIONCODE2, ' ', '')
                                ELSE
                                    EP.REINSDESIGNATIONCODE2
                            END
                        )
                  ) EDW_ReInsuranceDesig2,
           CONVERT(VARCHAR(30), [TransactionBranchCode]) EDW_Profit_Center_Code,
           CONVERT(   VARCHAR(5),
                      CASE
                          WHEN ATP.AwwFlag = 'Y' THEN
                              ATP.MasterAffiliateFlag
                          ELSE
                              --Not AWW Policy, continue to send Assumed/Direct Flag
                              ''
                      END
                  ) AS UDF_15_Master_Indicator,
           CONVERT(   VARCHAR(30),
                      CASE
                          WHEN ATP.AwwFlag = 'Y' THEN
                              --AWW Policy
                              CASE
                                  WHEN ATP.MasterAffiliateFlag = 'M' THEN
                                      [TransactionBranchCode] COLLATE Latin1_General_CI_AI
                                  WHEN ATP.MasterAffiliateFlag = 'A' THEN
                                      APAE.AFFILIATE_BRANCH_CD
                                  WHEN ATP.MasterAffiliateFlag = 'S' THEN
                                      APAE.AFFILIATE_BRANCH_CD
                              END
                          ELSE
                              --Not AWW Policy, continue to send Assumed/Direct Flag
                              [TransactionBranchCode]
                      END
                  ) AS EDW_Affiliate_Branch,
           CONVERT(VARCHAR(100), UPPER(ATP.PGM_PROGRAM_MANAGER)) AS EDW_Program_Indicator,
           CONVERT(VARCHAR(100), UPPER(ATP.DR_SUBPROGRAM)) AS EDW_Other_Indicator,
           --for Genius Load ORIGN_BRKR_CD into Transaction ID field to pass into Procede
           CONVERT(VARCHAR(10), 'U-' + RIGHT([PolicySectionDetailCode], 4)) PolicySectionDetail,
          -- [Max Occurrence Limit (USD)] Inward_Risk_Limit_Amount
		   PSD.OCC_LIMIT Inward_Risk_Limit_Amount
	    FROM [EARNINGS].[dbo].[tbl_ep_gp] EP
        JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD
            ON PSD.PLCY_SECT_DET_CD = EP.PolicySectionDetailCode COLLATE Latin1_General_CI_AI
        JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
            ON PSD.BE_ID = MPD.PLCY_SECT_DET
               AND MPD.mstr_plcy_cd_3 = 'Not classified at this level'
        JOIN EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
            ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD

        --		--AWW Table
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
            ON APAE.PLCY_NBR = ATP.PLCY_NBR COLLATE Latin1_General_CI_AI
        JOIN [DM_DataStandard].[Procede].[BranchMap] BM
            ON BM.BranchCode COLLATE DATABASE_DEFAULT = [TransactionBranchCode]
    --WHERE REPLACE(AccountingPeriod, '/', '') <= @AsAtDate
		WHERE Replace(AccountingPeriod,'/','') = @AsAtDate --Only current period 09/30/2020
          AND ISNULL([Earned Premium (USD)], 0) != 0
          AND [PolicySource] IN ( 'GENIUS', 'OPENBOX' )
          --Inward_Risk_Effective_Date
          --AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112))  >= '20171101'
          --Replace Inward Risk Effective Date with Expiration Date
          AND CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112)) >= '20171101'
          --	--[Product_Line]/[Coverage_Line]
          AND EP.[Product Department Code] = 'CEAR'
  
          -- ((EP.[Product Department Code] = 'P1' AND ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP') IN ( 'GEN', 'INT', 'RET' )))  UPR DISABLE

          --	--Profit_Center_Code 
          AND BM.ProcedeBranchCode IN ( 'AUS', 'LLYSIN', 'HNKAST', 'LLY', 'SINAST', 'LABUAN', 'SNGLYD', 'SWITZE',
                                        'DUBLIN', 'DUBLRI', 'HNGKNG', 'LONDON', 'LONDRI', 'LLYMIA', 'SNGPOR', 'ZURICH'
										,'LBRU'
                                      )

          --REINSDESIGNATIONCODE1
          AND ISNULL(RTRIM(EP.REINSDESIGNATIONCODE1), 'NULL') NOT IN ( 'RD104', 'RD105' )
          --REINSDESIGNATIONCODE2
          AND ISNULL(RTRIM(EP.REINSDESIGNATIONCODE2), 'NULL') NOT IN ( '14CP', '16ENE', '16MM', '17ENE', '17MM',
                                                                       'OBNT', 'DFPRX', '15ENE', '15MM', '18EMM'
                                                                     )
		 AND TransactionREVCD NOT in ('FSL', 'TRR')
    GROUP BY CONVERT(VARCHAR(30), [TransactionInsurerCode]),
             CONVERT(VARCHAR(24), [Policy Number]),
             CONVERT(NUMERIC(4, 0), YEAR([Inception Date])),
             CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Inception Date], 112)),
             CONVERT(
                        VARCHAR(8),
                        CASE
                            WHEN YEAR([Expiry Date]) > 2099 THEN
                                CONVERT(
                                           NUMERIC(8, 0),
                                           '2099' + SUBSTRING(CONVERT(VARCHAR(15), [Expiry Date], 112), 5, 4)
                                       )
                            ELSE
                                CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112))
                        END
                    ),
             CONVERT(VARCHAR(50), EP.[Product Department Code]),
             CONVERT(VARCHAR(50), ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP')),
             CONVERT(VARCHAR(10), [OriginalCurrencyCode]),
             CONVERT(VARCHAR(50), MPD.RISK_LOC_ST_NAME),
             CONVERT(   VARCHAR(30),
                        CASE
                            WHEN [RiskLocationStateCode] = 'Not classified at this level' THEN
                                '-9999'
                            ELSE
                                [RiskLocationStateCode]
                        END
                    ),
             CONVERT(VARCHAR(50), UPPER([Assured State])),
             CONVERT([NUMERIC](8, 0), REPLACE([AccountingPeriod], '/', '')),
             CONVERT(VARCHAR(100), RTRIM(EP.REINSDESIGNATIONCODE1)),
             CONVERT(VARCHAR(100),
                     RTRIM(   CASE
                                  WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' THEN
                                      REPLACE(EP.REINSDESIGNATIONCODE2, ' ', '')
                                  ELSE
                                      EP.REINSDESIGNATIONCODE2
                              END
                          )
                    ),
             CONVERT(VARCHAR(30), [TransactionBranchCode]),
             CONVERT(   VARCHAR(5),
                        CASE
                            WHEN ATP.AwwFlag = 'Y' THEN
                                ATP.MasterAffiliateFlag
                            ELSE
                                --Not AWW Policy, continue to send Assumed/Direct Flag
                                ''
                        END
                    ),
             CONVERT(   VARCHAR(30),
                        CASE
                            WHEN ATP.AwwFlag = 'Y' THEN
                                --AWW Policy
                                CASE
                                    WHEN ATP.MasterAffiliateFlag = 'M' THEN
                                        [TransactionBranchCode] COLLATE Latin1_General_CI_AI
                                    WHEN ATP.MasterAffiliateFlag = 'A' THEN
                                        APAE.AFFILIATE_BRANCH_CD
                                    WHEN ATP.MasterAffiliateFlag = 'S' THEN
                                        APAE.AFFILIATE_BRANCH_CD
                                END
                            ELSE
                                --Not AWW Policy, continue to send Assumed/Direct Flag
                                [TransactionBranchCode]
                        END
                    ),
             CONVERT(VARCHAR(100), UPPER(ATP.PGM_PROGRAM_MANAGER)),
             CONVERT(VARCHAR(100), UPPER(ATP.DR_SUBPROGRAM)),
             CONVERT(VARCHAR(10), 'U-' + RIGHT([PolicySectionDetailCode], 4)),
            -- [Max Occurrence Limit (USD)],
			 PSD.OCC_LIMIT,
             CONVERT(VARCHAR(10), UPPER([PolicySource]))

		--Onshore Construction XOL (OB only) 
		UNION
		SELECT CONVERT(VARCHAR(30), [TransactionInsurerCode]) Inward_Risk_Corp_ID,
           CONVERT(VARCHAR(24), [Policy Number]) AS Inward_Risk_ID,
           CONVERT(NUMERIC(4, 0), YEAR([Inception Date])) Inward_Risk_UW_Year,
           CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Inception Date], 112)) Inward_Risk_EffectiveDate,
           CONVERT(
                      VARCHAR(8),
                      CASE -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
                          WHEN YEAR([Expiry Date]) > 2099 THEN
                              CONVERT(NUMERIC(8, 0), '2099' + SUBSTRING(CONVERT(VARCHAR(15), [Expiry Date], 112), 5, 4))
                          ELSE
                              CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112))
                      END
                  ) Inward_Risk_ExpDate,
           CONVERT(VARCHAR(50), EP.[Product Department Code]) Product_Line_Code,
           CONVERT(VARCHAR(50), ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP')) Coverage_Line_Code,
           CONVERT(VARCHAR(50), 'NOMAP') Coverage_Sub_Line_Code,
           CONVERT(VARCHAR(10), [OriginalCurrencyCode]) Currency_Code,
           CONVERT(VARCHAR(50), MPD.RISK_LOC_ST_NAME) Risk_Location_State_Nane,
           CONVERT(VARCHAR(50), '-999') Risk_Location_State,
           CONVERT(   VARCHAR(30),
                      CASE
                          WHEN [RiskLocationStateCode] = 'Not classified at this level' THEN
                              '-9999'
                          ELSE
                              [RiskLocationStateCode]
                      END
                  ) Risk_Location_State_Code,
           CONVERT(VARCHAR(50), UPPER([Assured State])) ASSRD_ST,
           CONVERT(VARCHAR(10), UPPER([PolicySource])) Transaction_Source,
           SUM([Earned Premium (Original)]) Amount,
           CONVERT([NUMERIC](8, 0), REPLACE([AccountingPeriod], '/', '')) AccountingPeriod,
           CONVERT(VARCHAR(100), RTRIM(EP.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig,
           CONVERT(VARCHAR(100),
                   RTRIM(   CASE
                                WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' THEN
                                    REPLACE(EP.REINSDESIGNATIONCODE2, ' ', '')
                                ELSE
                                    EP.REINSDESIGNATIONCODE2
                            END
                        )
                  ) EDW_ReInsuranceDesig2,
           CONVERT(VARCHAR(30), [TransactionBranchCode]) EDW_Profit_Center_Code,
           CONVERT(   VARCHAR(5),
                      CASE
                          WHEN ATP.AwwFlag = 'Y' THEN
                              ATP.MasterAffiliateFlag
                          ELSE
                              --Not AWW Policy, continue to send Assumed/Direct Flag
                              ''
                      END
                  ) AS UDF_15_Master_Indicator,
           CONVERT(   VARCHAR(30),
                      CASE
                          WHEN ATP.AwwFlag = 'Y' THEN
                              --AWW Policy
                              CASE
                                  WHEN ATP.MasterAffiliateFlag = 'M' THEN
                                      [TransactionBranchCode] COLLATE Latin1_General_CI_AI
                                  WHEN ATP.MasterAffiliateFlag = 'A' THEN
                                      APAE.AFFILIATE_BRANCH_CD
                                  WHEN ATP.MasterAffiliateFlag = 'S' THEN
                                      APAE.AFFILIATE_BRANCH_CD
                              END
                          ELSE
                              --Not AWW Policy, continue to send Assumed/Direct Flag
                              [TransactionBranchCode]
                      END
                  ) AS EDW_Affiliate_Branch,
           CONVERT(VARCHAR(100), UPPER(ATP.PGM_PROGRAM_MANAGER)) AS EDW_Program_Indicator,
           CONVERT(VARCHAR(100), UPPER(ATP.DR_SUBPROGRAM)) AS EDW_Other_Indicator,
           --for Genius Load ORIGN_BRKR_CD into Transaction ID field to pass into Procede
           CONVERT(VARCHAR(10), 'U-' + RIGHT([PolicySectionDetailCode], 4)) PolicySectionDetail,
          -- [Max Occurrence Limit (USD)] Inward_Risk_Limit_Amount
		   PSD.OCC_LIMIT Inward_Risk_Limit_Amount
	    FROM [EARNINGS].[dbo].[tbl_ep_gp] EP
        JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD
            ON PSD.PLCY_SECT_DET_CD = EP.PolicySectionDetailCode COLLATE Latin1_General_CI_AI
        JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
            ON PSD.BE_ID = MPD.PLCY_SECT_DET
               AND MPD.mstr_plcy_cd_3 = 'Not classified at this level'
        JOIN EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
            ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
--		--AWW Table
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
            ON APAE.PLCY_NBR = ATP.PLCY_NBR COLLATE Latin1_General_CI_AI
        JOIN [DM_DataStandard].[Procede].[BranchMap] BM
            ON BM.BranchCode COLLATE DATABASE_DEFAULT = [TransactionBranchCode]
   		WHERE Replace(AccountingPeriod,'/','') = @AsAtDate --Only current period 09/30/2020
          AND ISNULL([Earned Premium (USD)], 0) != 0
          AND [PolicySource] IN ( 'OPENBOX' )
        
       	--[Product_Line]/[Coverage_Line]
          AND
          ( EP.[Product Department Code] = 'CD'
            AND 
			ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP') IN ('CDCA', 'CDCP')
           )
        
    GROUP BY CONVERT(VARCHAR(30), [TransactionInsurerCode]),
             CONVERT(VARCHAR(24), [Policy Number]),
             CONVERT(NUMERIC(4, 0), YEAR([Inception Date])),
             CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Inception Date], 112)),
             CONVERT(
                        VARCHAR(8),
                        CASE
                            WHEN YEAR([Expiry Date]) > 2099 THEN
                                CONVERT(
                                           NUMERIC(8, 0),
                                           '2099' + SUBSTRING(CONVERT(VARCHAR(15), [Expiry Date], 112), 5, 4)
                                       )
                            ELSE
                                CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112))
                        END
                    ),
             CONVERT(VARCHAR(50), EP.[Product Department Code]),
             CONVERT(VARCHAR(50), ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP')),
             CONVERT(VARCHAR(10), [OriginalCurrencyCode]),
             CONVERT(VARCHAR(50), MPD.RISK_LOC_ST_NAME),
             CONVERT(   VARCHAR(30),
                        CASE
                            WHEN [RiskLocationStateCode] = 'Not classified at this level' THEN
                                '-9999'
                            ELSE
                                [RiskLocationStateCode]
                        END
                    ),
             CONVERT(VARCHAR(50), UPPER([Assured State])),
             CONVERT([NUMERIC](8, 0), REPLACE([AccountingPeriod], '/', '')),
             CONVERT(VARCHAR(100), RTRIM(EP.REINSDESIGNATIONCODE1)),
             CONVERT(VARCHAR(100),
                     RTRIM(   CASE
                                  WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' THEN
                                      REPLACE(EP.REINSDESIGNATIONCODE2, ' ', '')
                                  ELSE
                                      EP.REINSDESIGNATIONCODE2
                              END
                          )
                    ),
             CONVERT(VARCHAR(30), [TransactionBranchCode]),
             CONVERT(   VARCHAR(5),
                        CASE
                            WHEN ATP.AwwFlag = 'Y' THEN
                                ATP.MasterAffiliateFlag
                            ELSE
                                --Not AWW Policy, continue to send Assumed/Direct Flag
                                ''
                        END
                    ),
             CONVERT(   VARCHAR(30),
                        CASE
                            WHEN ATP.AwwFlag = 'Y' THEN
                                --AWW Policy
                                CASE
                                    WHEN ATP.MasterAffiliateFlag = 'M' THEN
                                        [TransactionBranchCode] COLLATE Latin1_General_CI_AI
                                    WHEN ATP.MasterAffiliateFlag = 'A' THEN
                                        APAE.AFFILIATE_BRANCH_CD
                                    WHEN ATP.MasterAffiliateFlag = 'S' THEN
                                        APAE.AFFILIATE_BRANCH_CD
                                END
                            ELSE
                                --Not AWW Policy, continue to send Assumed/Direct Flag
                                [TransactionBranchCode]
                        END
                    ),
             CONVERT(VARCHAR(100), UPPER(ATP.PGM_PROGRAM_MANAGER)),
             CONVERT(VARCHAR(100), UPPER(ATP.DR_SUBPROGRAM)),
             CONVERT(VARCHAR(10), 'U-' + RIGHT([PolicySectionDetailCode], 4)),
            -- [Max Occurrence Limit (USD)],
			 PSD.OCC_LIMIT,
             CONVERT(VARCHAR(10), UPPER([PolicySource]))

		--Cyber Treaty 01/01/2021
		--UNION
		--SELECT CONVERT(VARCHAR(30), [TransactionInsurerCode]) Inward_Risk_Corp_ID,
  --         CONVERT(VARCHAR(24), [Policy Number]) AS Inward_Risk_ID,
  --         CONVERT(NUMERIC(4, 0), YEAR([Inception Date])) Inward_Risk_UW_Year,
  --         CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Inception Date], 112)) Inward_Risk_EffectiveDate,
  --         CONVERT(
  --                    VARCHAR(8),
  --                    CASE -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
  --                        WHEN YEAR([Expiry Date]) > 2099 THEN
  --                            CONVERT(NUMERIC(8, 0), '2099' + SUBSTRING(CONVERT(VARCHAR(15), [Expiry Date], 112), 5, 4))
  --                        ELSE
  --                            CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112))
  --                    END
  --                ) Inward_Risk_ExpDate,
  --         CONVERT(VARCHAR(50), EP.[Product Department Code]) Product_Line_Code,
  --         CONVERT(VARCHAR(50), ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP')) Coverage_Line_Code,
  --         CONVERT(VARCHAR(50), 'NOMAP') Coverage_Sub_Line_Code,
  --         CONVERT(VARCHAR(10), [OriginalCurrencyCode]) Currency_Code,
  --         CONVERT(VARCHAR(50), MPD.RISK_LOC_ST_NAME) Risk_Location_State_Nane,
  --         CONVERT(VARCHAR(50), '-999') Risk_Location_State,
  --         CONVERT(   VARCHAR(30),
  --                    CASE
  --                        WHEN [RiskLocationStateCode] = 'Not classified at this level' THEN
  --                            '-9999'
  --                        ELSE
  --                            [RiskLocationStateCode]
  --                    END
  --                ) Risk_Location_State_Code,
  --         CONVERT(VARCHAR(50), UPPER([Assured State])) ASSRD_ST,
  --         CONVERT(VARCHAR(10), UPPER([PolicySource])) Transaction_Source,
  --         SUM([Earned Premium (Original)]) Amount,
  --         CONVERT([NUMERIC](8, 0), REPLACE([AccountingPeriod], '/', '')) AccountingPeriod,
  --         CONVERT(VARCHAR(100), RTRIM(EP.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig,
  --         CONVERT(VARCHAR(100),
  --                 RTRIM(   CASE
  --                              WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' THEN
  --                                  REPLACE(EP.REINSDESIGNATIONCODE2, ' ', '')
  --                              ELSE
  --                                  EP.REINSDESIGNATIONCODE2
  --                          END
  --                      )
  --                ) EDW_ReInsuranceDesig2,
  --         CONVERT(VARCHAR(30), [TransactionBranchCode]) EDW_Profit_Center_Code,
  --         CONVERT(   VARCHAR(5),
  --                    CASE
  --                        WHEN ATP.AwwFlag = 'Y' THEN
  --                            ATP.MasterAffiliateFlag
  --                        ELSE
  --                            --Not AWW Policy, continue to send Assumed/Direct Flag
  --                            ''
  --                    END
  --                ) AS UDF_15_Master_Indicator,
  --         CONVERT(   VARCHAR(30),
  --                    CASE
  --                        WHEN ATP.AwwFlag = 'Y' THEN
  --                            --AWW Policy
  --                            CASE
  --                                WHEN ATP.MasterAffiliateFlag = 'M' THEN
  --                                    [TransactionBranchCode] COLLATE Latin1_General_CI_AI
  --                                WHEN ATP.MasterAffiliateFlag = 'A' THEN
  --                                    APAE.AFFILIATE_BRANCH_CD
  --                                WHEN ATP.MasterAffiliateFlag = 'S' THEN
  --                                    APAE.AFFILIATE_BRANCH_CD
  --                            END
  --                        ELSE
  --                            --Not AWW Policy, continue to send Assumed/Direct Flag
  --                            [TransactionBranchCode]
  --                    END
  --                ) AS EDW_Affiliate_Branch,
  --         CONVERT(VARCHAR(100), UPPER(ATP.PGM_PROGRAM_MANAGER)) AS EDW_Program_Indicator,
  --         CONVERT(VARCHAR(100), UPPER(ATP.DR_SUBPROGRAM)) AS EDW_Other_Indicator,
  --         --for Genius Load ORIGN_BRKR_CD into Transaction ID field to pass into Procede
  --         CONVERT(VARCHAR(10), 'U-' + RIGHT([PolicySectionDetailCode], 4)) PolicySectionDetail,
  --        -- [Max Occurrence Limit (USD)] Inward_Risk_Limit_Amount
		--   PSD.OCC_LIMIT Inward_Risk_Limit_Amount
	 --   FROM [EARNINGS].[dbo].[tbl_ep_gp] EP
  --      JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD
  --          ON PSD.PLCY_SECT_DET_CD = EP.PolicySectionDetailCode COLLATE Latin1_General_CI_AI
  --      JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
  --          ON PSD.BE_ID = MPD.PLCY_SECT_DET
  --             AND MPD.mstr_plcy_cd_3 = 'Not classified at this level'
  --      JOIN EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
  --          ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD

  --      --		--AWW Table
  --      LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
  --          ON APAE.PLCY_NBR = ATP.PLCY_NBR COLLATE Latin1_General_CI_AI
  --      JOIN [DM_DataStandard].[Procede].[BranchMap] BM
  --          ON BM.BranchCode COLLATE DATABASE_DEFAULT = [TransactionBranchCode]
  --  --WHERE REPLACE(AccountingPeriod, '/', '') <= @AsAtDate
		--WHERE Replace(AccountingPeriod,'/','') = @AsAtDate --Only current period 09/30/2020
  --        AND ISNULL([Earned Premium (USD)], 0) != 0
  --        AND [PolicySource] IN ( 'GENIUS', 'OPENBOX' )
  --        --SD-215581  Inward_Risk_Effective_Date 
  --        AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112))  < '20230101'
  --        --Replace Inward Risk Effective Date with Expiration Date
  --        AND CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112)) >= '20210101'
  --        --	--[Product_Line]/[Coverage_Line]
  --        AND
  --        ( EP.[Product Department Code] = 'C2E'
  --          AND 
		--	ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP') IN ('C4O', 'C2ECYB','C6H','C6V')
  --         )
  --        --Profit_Center_Code 
  --        AND BM.ProcedeBranchCode IN ( 
		--			'ATLANT',
		--			'BDA' ,  
		--			'BERMUD',
		--			'BOSTON',
		--			'CHICAG',
		--			'DALLAS',
		--			'FARMGT',
		--			'LLYBDA',
		--			'MIAMI',
		--			'NEWYOR',
		--			'PHILA' ,
		--			'SANFRA',
		--			'SOCAL' ,
		--			'SWSBDA',
		--			'TORNTO' )
		-- AND TransactionREVCD NOT in ('FSL', 'TRR')
  --  GROUP BY CONVERT(VARCHAR(30), [TransactionInsurerCode]),
  --           CONVERT(VARCHAR(24), [Policy Number]),
  --           CONVERT(NUMERIC(4, 0), YEAR([Inception Date])),
  --           CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Inception Date], 112)),
  --           CONVERT(
  --                      VARCHAR(8),
  --                      CASE
  --                          WHEN YEAR([Expiry Date]) > 2099 THEN
  --                              CONVERT(
  --                                         NUMERIC(8, 0),
  --                                         '2099' + SUBSTRING(CONVERT(VARCHAR(15), [Expiry Date], 112), 5, 4)
  --                                     )
  --                          ELSE
  --                              CONVERT(NUMERIC(8, 0), CONVERT(VARCHAR(15), [Expiry Date], 112))
  --                      END
  --                  ),
  --           CONVERT(VARCHAR(50), EP.[Product Department Code]),
  --           CONVERT(VARCHAR(50), ISNULL(RTRIM(EP.[LOB_CD]), 'NOMAP')),
  --           CONVERT(VARCHAR(10), [OriginalCurrencyCode]),
  --           CONVERT(VARCHAR(50), MPD.RISK_LOC_ST_NAME),
  --           CONVERT(   VARCHAR(30),
  --                      CASE
  --                          WHEN [RiskLocationStateCode] = 'Not classified at this level' THEN
  --                              '-9999'
  --                          ELSE
  --                              [RiskLocationStateCode]
  --                      END
  --                  ),
  --           CONVERT(VARCHAR(50), UPPER([Assured State])),
  --           CONVERT([NUMERIC](8, 0), REPLACE([AccountingPeriod], '/', '')),
  --           CONVERT(VARCHAR(100), RTRIM(EP.REINSDESIGNATIONCODE1)),
  --           CONVERT(VARCHAR(100),
  --                   RTRIM(   CASE
  --                                WHEN EP.REINSDESIGNATIONCODE2 = '11 GPE' THEN
  --                                    REPLACE(EP.REINSDESIGNATIONCODE2, ' ', '')
  --                                ELSE
  --                                    EP.REINSDESIGNATIONCODE2
  --                            END
  --                        )
  --                  ),
  --           CONVERT(VARCHAR(30), [TransactionBranchCode]),
  --           CONVERT(   VARCHAR(5),
  --                      CASE
  --                          WHEN ATP.AwwFlag = 'Y' THEN
  --                              ATP.MasterAffiliateFlag
  --                          ELSE
  --                              --Not AWW Policy, continue to send Assumed/Direct Flag
  --                              ''
  --                      END
  --                  ),
  --           CONVERT(   VARCHAR(30),
  --                      CASE
  --                          WHEN ATP.AwwFlag = 'Y' THEN
  --                              --AWW Policy
  --                              CASE
  --                                  WHEN ATP.MasterAffiliateFlag = 'M' THEN
  --                                      [TransactionBranchCode] COLLATE Latin1_General_CI_AI
  --                                  WHEN ATP.MasterAffiliateFlag = 'A' THEN
  --                                      APAE.AFFILIATE_BRANCH_CD
  --                                  WHEN ATP.MasterAffiliateFlag = 'S' THEN
  --                                      APAE.AFFILIATE_BRANCH_CD
  --                              END
  --                          ELSE
  --                              --Not AWW Policy, continue to send Assumed/Direct Flag
  --                              [TransactionBranchCode]
  --                      END
  --                  ),
  --           CONVERT(VARCHAR(100), UPPER(ATP.PGM_PROGRAM_MANAGER)),
  --           CONVERT(VARCHAR(100), UPPER(ATP.DR_SUBPROGRAM)),
  --           CONVERT(VARCHAR(10), 'U-' + RIGHT([PolicySectionDetailCode], 4)),
  --          -- [Max Occurrence Limit (USD)],
		--	 PSD.OCC_LIMIT,
  --           CONVERT(VARCHAR(10), UPPER([PolicySource]))
  ;

	COMMIT TRANSACTION 
END TRY
BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

  --       EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
  --          @pn_rows_processed = @vn_rows_processed,
  --          @pdt_process_start_datetime = @vdt_process_start_datetime,
  --          @pdt_data_datetime = @vdt_data_datetime,
  --          @pdt_process_end_datetime = @vdt_process_end_datetime,
  --          @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
  --          @pn_max_processed_event_id = @vn_max_event_id
            
		--/*Log error in error_log table */

  --      EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
  --          @object_name = @vs_object_name, @user_message = @vs_user_message,
  --          @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH

