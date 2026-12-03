-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Update_STG_TDS_Financials_Procede_RI


CREATE  PROCEDURE dbo.usp_Update_STG_TDS_Financials_Procede_RI
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_Update_STG_TDS_Financials_Procede_RI
	**		Desc:	Updates Procede staging table [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
	**              Code was moved from Procede_Outward_RI_Premium.dtsx
	**		Tables:  [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		03/07/2012	Masha Shtaveman		initial verstion
	**		03/25/2012  Masha Shtaveman     Added LOB update for Dragon only
	**		04/22/2013  Masha Shtaveman		Added Accounting To , Earnings Start, Earnings End Dates updates for Genius only
	**		05/24/2013  Masha Shtaveman		Added BUSINESSTYPECODE updates for Dragon only
	**		10/01/2013  Vikram Bade			Added an Update statement to update 24 Ceded Transactions for Genius which never made to EDW to force them to October Booking Periods
	**      10/10/2013  Masha Shtaveman     Added BUSINESSTYPECODE updates for Genius
	**      10/10/2013  Masha Shtaveman     Use ID instead of Code from Direct record in RDU to update
	**                                      TransactionBranchCode, TransactionAssuredCode, TransactionASLOB to remove additional joins
	**		11/20/2013  Masha Shtaveman		Modified TransactionAssuredCode update
	**		12/04/2013  Masha Shtaveman		Modified Branch update 
	**      12/11/2013  Masha Shtaveman     Added update of Earnings/Accounting dates for Dragon
	**      12/16/2013  Masha Shtaveman     OPENBOX
	**		05/02/2014  Masha Shtaveman		Update LineOfBusiness, TXN_PROD_DEPT_CD for Genius
	**		05/20/2014  Vikram Bade			Fix the OB Update statement to change the And condition to "and DIR.CEDED_MSTR_PLCY_OID ='9033237'"
	**      09/18/2014  Masha Shtaveman		Update ICP for Bermuda Retro cessions
	**		01/21/2015  Masha Shtaveman		Update TXN_PROD_DEPT_CD for Dragon
	**		02/05/2015  Masha Shtaveman		Update TXN_PROD_DEPT_CD for OB
	**		06/04/2015  Masha Shtaveman		Added updates from [RS_DIRECT_UNDERWRITING_IN]
	**		06/22/2016  Masha Shtaveman		Added updates for Genius UPR transactions
	**		12/06/2016  Masha Shtaveman		Use Procede Branch for Genius UPR transactions
	**		01/12/2017	Masha Shtaveman		Use Procede  Branch for OB instead of hardcoding to LLY.
	**		12/06/2016  Masha Shtaveman		FIRSTGEN,	Use Procede Branch for ALL Genius  transactions
	**		06/28/2017	Masha Shtaveman		IsNull for ICP updates
	**		07/07/2017	Masha Shtaveman		FIRSTGEN updates modified
  **    08/21/2017	Robert Mc Gonigle Added source_key.
	**	                                AccuRev #3928, Jira #: SD-10884, CCB #: 9099	
	**		03/16/2017	MAS					WEBSURE updates added
	**		11/05/2018	MAS					Vault updates added
	**      11/16/2020 MAS FFWW changes
	**		07/21/2021	Tom Pickrell		Add update statistics to [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] table
	**		12/07/2021  Masha Shtaveman		Update proc to use _EDW or cognos] ATT_ tables instead of kaido att_ tables. 
	**		02/11/2022 Masha Shtaveman      Remove Vault logic
	**		2024/05/23  MAS					Logic for source 18 for PREMIUM AUC
	**      2024/12/05  V.Savchuk           Using of _IN tables removed
	**		2025/02/04  Colin Daley			Expand update to include PRM_HK_NOVATION data 
	**		2025/06/18	MAS					Use #TEMP table for Genius updates r2.0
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
	
	Declare @current_partition_date datetime

    BEGIN TRY 

        BEGIN TRANSACTION 

		SELECT  @current_partition_date = current_partition_date 
        FROM    EDW_PREPROD..partition_manager
        WHERE   table_name = 'ALL'
		
			/* 1. From SSIS step: Update STG_TDS_Financials_Procede_RI */
			
			update [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			set [LineOfBusiness]='-9999'
			where [LineOfBusiness] IS NULL

			/*populate column RSDU_Audit_Number for non-UPR transactions to improve Update performance*/
			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			SET RSDU_Audit_Number = LEFT(TransactionID,2) + '.' + substring(TransactionID, 3, len(TransactionID)) 
			WHERE IRSourceCode ='WEBSUR'--IN ('WEBSUR', 'STDFST','VAULT')
			and  TransactionID not like '%U%'

			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
		--	SET RSDU_Audit_Number =  LEFT(TransactionID,1)+ '.' +substring(TransactionID, 2, len(TransactionID))
			SET RSDU_Audit_Number = CASE LEFT(TransactionID,1) WHEN 1 THEN LEFT(TransactionID,2) + '.' + substring(TransactionID, 3, len(TransactionID)) 
				ELSE LEFT(TransactionID,1)+ '.' +substring(TransactionID, 2, len(TransactionID)) END 
			WHERE IRSourceCode ='PRMIUM'
			and  TransactionID not like '%U%'

			--UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET RSDU_Audit_Number =  LEFT(TransactionID,1)+ '.' + substring(TransactionID, 2, len(TransactionID)) 
			--WHERE IRSourceCode = 'FIRSTG'
			--			AND SUBSTRING(TransactionID, 1, 1) = '9' 
			--and  TransactionID not like '%U%'

			--UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET RSDU_Audit_Number =  LEFT(TransactionID,2)+ '.' + substring(TransactionID, 3, len(TransactionID)) 
			--WHERE IRSourceCode = 'FIRSTG'
			--			AND SUBSTRING(TransactionID, 1, 1) = '1'
			--and  TransactionID not like '%U%'

			update statistics [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]

			/**************************************************************/
			/*DRAGON UPDATES************************************************/
			/**************************************************************/
			
			/* 2. From SSIS step: Update Dragon Policy Info on STG_TDS_Financials_Procede_RI  - Step 1 */
			
			--UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET 
			--[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,
			--FinProdGroup = DIR.FinProdGroup,
			--TransactionASLOB = aslob.transaction_aslob_code,
			--RESERVEGROUP = DIR.RESERVEGROUP,
			--ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			--ICP = DIR.TRANSACTIONICP,
			--transactionassuredcode = tass.transaction_assured_code,
			--TransactionBranchCode = MapBranch.ProcedeBranchCode
			--FROM 
			--	[EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			--INNER JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			-- ON DIR.DARWIN_TRX_ID = TRX.DARWIN_TRX_ID
			--AND DIR.COVERAGE collate database_default =  TRX.COVERAGE 
			--AND DIR.CEDED_MSTR_PLCY_OID = '9033237'
			--INNER JOIN
			--    	[EDW_PREPROD].[dbo].ATT_TRANSACTION_ASLOB aslob 
			--	on DIR.TRANSACTION_ASLOB_OID collate database_default = aslob.BE_ID and aslob.end_date = '12/31/9999'
			--Inner join 
			--[EDW_PREPROD].[dbo].ATT_TXN_BRCH b ON DIR.TXN_BRCH_OID = b.BE_ID and b.end_date = '12/31/9999'
			--inner join 
			--[DM_DataStandard].[Procede].BranchMap MapBranch ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode
			--left outer  join 
			--[EDW_PREPROD].[dbo].ATT_TRANSACTION_ASSURED tass on DIR.TRANSACTION_ASSURED_OID collate database_default = tass.BE_ID and tass.end_date = '12/31/9999'
			--WHERE TRX.IRSourceCode=  'DRAGON


			---03/06/2013 Modified Original Update logic based on Ryan's recomendations to improve performance
			---03/25/2013 Added LOB update for Dragon transactions
			---10/10/2013 Use ID's instead of Codes from Direct record
			SELECT 
			   DIR.DIRECT_MSTR_PLCY_OID
			   ,DIR.FinProdGroup
			   --,aslob.transaction_aslob_code
			   ,DIR.TRANSACTION_ASLOB_OID
			   ,DIR.RESERVEGROUP
			   ,DIR.TRANSACTIONICPFLAG
			   ,DIR.TRANSACTIONICP
			   --, tass.transaction_assured_code
			   ,DIR.TRANSACTION_ASSURED_OID
			   --,MapBranch.ProcedeBranchCode
			   ,DIR.TXN_BRCH_OID
			   ,dir.DARWIN_TRX_ID
			   ,DIR.COVERAGE
			   ,lob.TRANSACTION_LINE_OF_BUSIN--LOB Added
			   ,DIR.BUSINESSTYPECODE --mas 05/23/2013
			   ,DIR.EARNINGS_START_DATE
			   ,DIR.EARNINGS_END_DATE
			   ,DIR.ACCOUNTED_FROM_DAY__OID
			   ,DIR.ACCOUNTED_TO_DAY__OID
			   ,DIR.TXN_PROD_DEPT_CD --01/21/2015
			   ,DIR.FairFax_Worldwide --10/14/2020
			INTO #T
			FROM     [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR 
				--INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_ASLOB aslob ON DIR.TRANSACTION_ASLOB_OID COLLATE database_default = aslob.BE_ID  
				INNER JOIN [EDW_PREPROD].[dbo].MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
				--INNER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b ON DIR.TXN_BRCH_OID = b.BE_ID  
				--INNER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch ON b.TXN_BRCH_CD COLLATE database_default = MapBranch.BranchCode
				--LEFT OUTER  JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_ASSURED tass ON DIR.TRANSACTION_ASSURED_OID COLLATE database_default = tass.BE_ID 
			WHERE --DIR.accounting_period_date >= @current_partition_date AND 
				DIR.CEDED_MSTR_PLCY_OID = '9033237' AND 
				DIR.DIRECT_MSTR_PLCY_OID like 'D%'
			
			--and b.end_date = '12/31/9999'
			--and aslob.end_date = '12/31/9999' 
			--AND tass.end_date = '12/31/9999'
            
            --CREATE NONCLUSTERED INDEX tmpidx ON [dbo].[#T] ([DARWIN_TRX_ID])
            --INCLUDE ([DIRECT_MSTR_PLCY_OID],[FinProdGroup],[transaction_aslob_code],[RESERVEGROUP],[TRANSACTIONICPFLAG],[TRANSACTIONICP],[transaction_assured_code],[ProcedeBranchCode],[COVERAGE])

			CREATE NONCLUSTERED INDEX tmpidx ON [dbo].[#T] ([DARWIN_TRX_ID])
            INCLUDE ([DIRECT_MSTR_PLCY_OID],[FinProdGroup],TRANSACTION_ASLOB_OID,[RESERVEGROUP],[TRANSACTIONICPFLAG],[TRANSACTIONICP],TRANSACTION_ASSURED_OID,TXN_BRCH_OID,[COVERAGE])

			CREATE NONCLUSTERED INDEX tmpstgidx ON [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]([DARWIN_TRX_ID])
            INCLUDE ([COVERAGE])

			UPDATE   [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			SET      [DIRECT_MASTER_POLICY] = #T.DIRECT_MSTR_PLCY_OID
					, FinProdGroup = #T.FinProdGroup
					--, TransactionASLOB = #T.transaction_aslob_code
					, TransactionASLOB = #T.TRANSACTION_ASLOB_OID
					, RESERVEGROUP = #T.RESERVEGROUP
					, ICP_FLAG = #T.TRANSACTIONICPFLAG
					, ICP = ISNULL(#T.TRANSACTIONICP,0.00)
					--, transactionassuredcode = #T.transaction_assured_code
					, transactionassuredcode = #T.TRANSACTION_ASSURED_OID
					--, TransactionBranchCode = #T.ProcedeBranchCode
					, TransactionBranchCode = #T.TXN_BRCH_OID
					, LineOfBusiness =  #T.TRANSACTION_LINE_OF_BUSIN--LOB update
					, BUSINESSTYPECODE = #T.BUSINESSTYPECODE --mas 05/23/2013
					, EarningsStart = #T.EARNINGS_START_DATE 
					, EarningsEnd = #T.EARNINGS_END_DATE 
					, time_AccountedFromDate = #T.ACCOUNTED_FROM_DAY__OID
					, time_AccountedToDate = #T.ACCOUNTED_TO_DAY__OID
					,TXN_PROD_DEPT_CD = #T.TXN_PROD_DEPT_CD --01/21/2015
					,FairFax_Worldwide = #T.FairFax_Worldwide--10/14/2020
			FROM #T INNER JOIN [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			ON #T.DARWIN_TRX_ID = TRX.DARWIN_TRX_ID 
            AND #T.COVERAGE COLLATE database_default = TRX.COVERAGE

			drop table #T

			--All the transactions should be now in 
			/* 2. From SSIS step: Update Dragon Policy Info on STG_TDS_Financials_Procede_RI - Step 2 */
			--Update fields not available in Procede from the allocation view - 
			--for transaction that do not have records for specified DARWIN_TRX_ID in RDU
			--UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET
			--[DIRECT_MASTER_POLICY] = MPD.BE_ID,
			--FinProdGroup  = DIR.financial_Product_Grp,
			----TransactionASLOB  = DIR.ASLOB,
			--TransactionASLOB  = aslob.BE_ID,
			--RESERVEGROUP = L.RESERVEGROUP,
			----TransactionBranchCode = MapBranch.ProcedeBranchCode,
			--TransactionBranchCode = b.BE_ID,
			--LineOfBusiness =  DIR.EDWLOBCODE, --LOB Update
			--transactionassuredcode = ISNULL(tass.BE_ID , '22963056'),
			--EarningsStart = DIR.POLICY_TRX_EFF_DATE ,
			--EarningsEnd = DIR.POLICY_EARNINGS_END_DATE ,
			--time_AccountedFromDate = mt_afrom.BE_ID,
			--time_AccountedToDate = mt_ato.BE_ID
			--FROM 
			--[EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX	
			--Join [SRC_DRW_DB].[dbo].[V_EDW_PREMIUM_ALLOCATIONS_FULL ] DIR
			--	on DIR.DARWIN_TRX_ID = TRX.DARWIN_TRX_ID
			--	   AND DIR.COVERAGE_CODE   =  TRX.COVERAGE
			--JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD 
			--ON MPD.PLCY_NBR collate database_default = DIR.POLICY_NUMBER + '/' + DIR.Policy_SUBID 
			--AND MPD.RISK_LOC_ST_CD collate database_default = DIR.POLICY_ACCOUNT_STATE AND MPD.BE_ID like 'DSD%'
			--JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE L
			--ON L.FINANCIAL_PRODUCT_GRP = DIR.financial_Product_Grp
			----inner join 
			----[DM_DataStandard].[Procede].BranchMap MapBranch ON DIR.TRXBRANCHBUCODE collate database_default = MapBranch.BranchCode
			--LEFT OUTER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_ASLOB aslob ON DIR.ASLOB COLLATE database_default = aslob.transaction_aslob_code 
			--LEFT OUTER  JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b ON DIR.TRXBRANCHBUCODE COLLATE database_default = b.txn_brch_cd 
			--LEFT OUTER  JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_ASSURED tass ON trx.transactionassuredcode COLLATE database_default = tass.transaction_assured_code 
			--INNER JOIN EDW_PREPROD.dbo.map_time mt_afrom ON 
			--	convert(varchar(4),year(DIR.POLICY_TRX_EFF_DATE)) + 'M' + case when month(DIR.POLICY_TRX_EFF_DATE) < 10 then '0' else '' end + convert(varchar(2),month(DIR.POLICY_TRX_EFF_DATE)) + 'D' + case when day(DIR.POLICY_TRX_EFF_DATE) < 10 then '0' else '' end + convert(varchar(2),day(DIR.POLICY_TRX_EFF_DATE))  
			--		= mt_afrom.DAY_CODE
			--INNER JOIN EDW_PREPROD.dbo.map_time mt_ato ON 
			--	convert(varchar(4),year(DIR.POLICY_EARNINGS_END_DATE)) + 'M' + case when month(DIR.POLICY_EARNINGS_END_DATE) < 10 then '0' else '' end + convert(varchar(2),month(DIR.POLICY_EARNINGS_END_DATE)) + 'D' + case when day(DIR.POLICY_EARNINGS_END_DATE) < 10 then '0' else '' end + convert(varchar(2),day(DIR.POLICY_EARNINGS_END_DATE)) 
			--		= mt_ato.DAY_CODE
			--WHERE TRX.IRSourceCode =  'DRAGON' 
			--and TRX.DARWIN_TRX_ID  != 0
			--and ICP_FLAG = '-9999'
			--AND b.end_date = '12/31/9999'
			--AND aslob.end_date = '12/31/9999'
			--AND tass.end_date = '12/31/9999'

			drop INDEX  tmpstgidx on [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]

			
			/* 3. From SSIS step: Update ICP for Dragon Policy - Step 3 */
			--08/07 Modified to update based on the Policy only, using the most recent record
			--for transaction that do not have records for specified DARWIN_TRX_ID in RDU
			--09/05 Modified to use InwardRiskUID and GeoLocationOfRisk instead of DARWIN_TRX_ID
			--03/04/2013 Modified to not use old mapping table [MAP_DIRECT_POLICY_PROCEDE], 
			--use DIRECT_MSTR_PLCY_OID that was populated in the previous step
			;
			With CTE as
			(      SELECT
					   ROW_NUMBER() OVER (PARTITION BY  RDU.DIRECT_MSTR_PLCY_OID ORDER BY TRANSACTION_DATE Desc) as RowNumb
						,TRX.[InwardRiskUID]
						,TRX.[PolicyState]
						,ICP_FLAG = RDU.TRANSACTIONICPFLAG  
						,ICP = ISNULL(RDU.TRANSACTIONICP,0.00)
			 FROM 
				[EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX	
			JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
			ON RDU.DIRECT_MSTR_PLCY_OID collate SQL_Latin1_General_CP1_CI_AS = TRX.DIRECT_MASTER_POLICY
			where TRX.DARWIN_TRX_ID  != 0 
			and ICP_FLAG = '-9999'
			and RDU.CEDED_MSTR_PLCY_OID ='9033237'
			) 

			UPDATE TRX
			SET ICP_FLAG = CTE.ICP_FLAG,
				ICP = ISNULL(CTE.ICP,0.00)
			FROM 
				[EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX	
			INNER JOIN CTE ON CTE.InwardRiskUID = TRX.InwardRiskUID 
			AND TRX.[PolicyState] = CTE.[PolicyState] AND CTE.RowNumb = 1
			WHERE TRX.ICP_FLAG = '-9999' 
			

			--Old ICP update logic - use in case some rows not updated by first statement
			--Update ICP fields not available in Procede  
			--for transaction that do not have records for specified DARWIN_TRX_ID in RDU
			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]  
			SET  ICP_FLAG = RDU.TRANSACTIONICPFLAG,  
			ICP = ISNULL(RDU.TRANSACTIONICP,0.00)
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX 
			JOIN  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
			ON RDU.DIRECT_MSTR_PLCY_OID collate SQL_Latin1_General_CP1_CI_AS = TRX.DIRECT_MASTER_POLICY
			  -- AND RDU.COVERAGE collate SQL_Latin1_General_CP1_CI_AS = TRX.COVERAGE --commented as per Tom P.
			WHERE TRX.DARWIN_TRX_ID  != 0
			and ICP_FLAG = '-9999'
			and RDU.CEDED_MSTR_PLCY_OID ='9033237'

			/********************************************************************/
			/******* GENIUS/FIRSTG/WEBSUR BRANCH UPDATES *******/
			/********************************************************************/
			/*4a Use Branch from Procede */
			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			SET	TransactionBranchCode = b.BE_ID
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch 
				ON TRX.TransactionBranchCode collate database_default = MapBranch.ProcedeBranchCode
			INNER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b 
				ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999' 
			--INNER JOIN [EDW_PREPROD].[cognos].[att_branch] b 
			--	ON b.BRANCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999'
			WHERE TRX.IRSourceCode IN ('GENIUS','WEBSUR','PRMIUM')
			
			/********************************************************************/
			/******* GENIUS UPDATES *******/
			/********************************************************************/
			/* 4. From SSIS step: Update Genius Policy Info on STG_TDS_Financials_Procede_RI */
			--UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET 
			--[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,
			----TransactionASLOB = aslob.transaction_aslob_code,
			--TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			--ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			--ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			----transactionassuredcode = tass.transaction_assured_code,
			----TransactionBranchCode = MapBranch.ProcedeBranchCode, --use Branch from Procede
			--transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			----TransactionBranchCode = DIR.TXN_BRCH_OID,
			--OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			--[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			--[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			--,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			--,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			--,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			--,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			--,LineOfBusiness   = lob.TRANSACTION_LINE_OF_BUSIN--04/08/2014
			--,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			--,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			--,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			--,FairFax_Worldwide = DIR.FairFax_Worldwide--10/14/2020
			--FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			--INNER JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			--	ON DIR.AUDIT_NBR + DIR.StatsSecSeq collate database_default = TRX.TransactionID and DIR.PREMIUM != 0
			----INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_LOB lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			--INNER JOIN [EDW_PREPROD].[dbo].MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  

			----INNER JOIN 	[EDW_PREPROD].[dbo].ATT_TRANSACTION_ASLOB aslob 
			----	ON DIR.TRANSACTION_ASLOB_OID collate database_default = aslob.BE_ID and aslob.end_date = '12/31/9999'
			----INNER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b 
			----	ON DIR.TXN_BRCH_OID = b.BE_ID and b.end_date = '12/31/9999'
			----INNER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch 
			----	ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode
			----LEFT OUTER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_ASSURED tass 
			----	ON DIR.TRANSACTION_ASSURED_OID collate database_default = tass.BE_ID and tass.end_date = '12/31/9999'
			--WHERE TRX.IRSourceCode ='GENIUS'
			

			--new code 06/18
			SELECT 
			[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,
			--TransactionASLOB = aslob.transaction_aslob_code,
			TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			--transactionassuredcode = tass.transaction_assured_code,
			--TransactionBranchCode = MapBranch.ProcedeBranchCode, --use Branch from Procede
			transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			--TransactionBranchCode = DIR.TXN_BRCH_OID,
			OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = lob.TRANSACTION_LINE_OF_BUSIN--04/08/2014
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			,FairFax_Worldwide = DIR.FairFax_Worldwide--10/14/2020
			,TRX.TransactionID
			INTO #TEMP
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
				ON DIR.AUDIT_NBR + DIR.StatsSecSeq collate database_default = TRX.TransactionID and DIR.PREMIUM != 0
			INNER JOIN [EDW_PREPROD].[dbo].MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			WHERE TRX.IRSourceCode ='GENIUS'


			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			SET 
			[DIRECT_MASTER_POLICY] = DIR.[DIRECT_MASTER_POLICY],
			TransactionASLOB = DIR.TransactionASLOB,
			ICP_FLAG = DIR.ICP_FLAG, 
			ICP = DIR.ICP,
			transactionassuredcode = DIR.transactionassuredcode,
			OrigBrkrCode = DIR.OrigBrkrCode, --Genius Only
			[Time_AccountedFromDate] = DIR.[Time_AccountedFromDate], --Genius Only
			[TotalEarningDays] = DIR.[TotalEarningDays] -- Genius Only
			,[Time_AccountedToDate] = DIR.[Time_AccountedToDate] --Genius Only 04/22/2013
			,EarningsStart = DIR.EarningsStart --Genius Only 04/22/2013
			,EarningsEnd = DIR.EarningsEnd --Genius Only 04/22/2013
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = DIR.LineOfBusiness--04/08/2014
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			,FairFax_Worldwide = DIR.FairFax_Worldwide--10/14/2020
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN #TEMP DIR     ON DIR.TransactionID = TRX.TransactionID 
			WHERE TRX.IRSourceCode ='GENIUS'

			drop table #TEMP
			

			--*******************
			--GENIUS AND OPENBOX UPR UPDATE
			--update Genius and OPENBOX together
			--*******************
			;
			With CTE as
			(      SELECT 
					   ROW_NUMBER() OVER (PARTITION BY  DIR.DIRECT_MSTR_PLCY_OID, PSD.PLCY_SECT_DET_CD ORDER BY MT_TD.K2PERIOD_OF_TIME Desc) as RowNumb
			,MPD.PLCY_NBR, MT_TD.K2PERIOD_OF_TIME EntryDate, [DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,PSD.PLCY_SECT_DET_CD
			--TransactionASLOB = aslob.transaction_aslob_code,
			,TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			--transactionassuredcode = tass.transaction_assured_code,
			--TransactionBranchCode = MapBranch.ProcedeBranchCode,
			transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			TransactionBranchCode = DIR.TXN_BRCH_OID,
			OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = lob.TRANSACTION_LINE_OF_BUSIN--04/08/2014
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			,FairFax_Worldwide = DIR.FairFax_Worldwide--10/14/2020
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			--INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_LOB lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			INNER JOIN [EDW_PREPROD].[dbo].MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			on DIR.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON DIR.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
			LEFT OUTER JOIN   EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 
			ON  PSD.BE_ID = MPD.PLCY_SECT_DET and MPD.mstr_plcy_cd_3 = 'Not classified at this level'
			WHERE isNull(DIR.PREMIUM,0) != 0
			and DIR.CEDED_MSTR_PLCY_OID ='9033237'
			AND ATP.POLICY_SOURCE IN ('OPENBOX', 'GENIUS')
			AND MT_TD.K2PERIOD_OF_TIME>='01/01/2013'
			)

 
			UPDATE TRX SET 
			[DIRECT_MASTER_POLICY] = DIR.[DIRECT_MASTER_POLICY],
			TransactionASLOB = DIR.TransactionASLOB,
			ICP_FLAG = DIR.ICP_FLAG, 
			ICP = ISNULL(DIR.ICP,0.00),
			transactionassuredcode = DIR.transactionassuredcode,
			--TransactionBranchCode = DIR.TransactionBranchCode,
			TransactionBranchCode =ISNULL(b.BE_ID, TRX.TransactionBranchCode) ,-- Use Procede Branch
			OrigBrkrCode = DIR.OrigBrkrCode, 
			[Time_AccountedFromDate] = DIR.[Time_AccountedFromDate], 
			[TotalEarningDays] = DIR.[TotalEarningDays] 
			,[Time_AccountedToDate] = DIR.[Time_AccountedToDate] 
			,EarningsStart = DIR.EarningsStart 
			,EarningsEnd = DIR.EarningsEnd 
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = DIR.LineOfBusiness
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD 
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]		
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	
			,FairFax_Worldwide = DIR.FairFax_Worldwide--10/14/2020
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN CTE DIR ON  DIR.PLCY_NBR =  TRX.[TransactionRef2] collate database_default	
			AND 'U-'+ RIGHT(DIR.PLCY_SECT_DET_CD,4) collate database_default = TRX.TransactionID 
			AND RowNumb =1
			LEFT OUTER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch 
				ON TRX.TransactionBranchCode collate database_default = MapBranch.ProcedeBranchCode
			LEFT OUTER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b 
				ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999' 
			--LEFT OUTER JOIN [EDW_PREPROD].[cognos].[att_branch] b 
			--	ON b.BRANCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999'
			where TRX.IRSourceCode IN (  'OBOX' ,'GENIUS') 
			and TRX.TransactionID like '%U%'

			
			/********************************************************************/
			/******* FIRSTGEN/WEBSURE/STEADFAST/VAULT non-UPR UPDATES *******/
			/********************************************************************/
			/* 4. From SSIS step: Update Policy Info on STG_TDS_Financials_Procede_RI */

			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			SET 
			[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,
			TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = lob.TRANSACTION_LINE_OF_BUSIN--04/08/2014
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			--	ON   Replace(DIR.AUDIT_NBR,'.','' )collate database_default = TRX.TransactionID and DIR.PREMIUM != 0
			ON   DIR.AUDIT_NBR collate database_default = TRX.RSDU_Audit_Number and (DIR.PREMIUM != 0 OR dir.AUDIT_NBR LIKE '7.nov%') -- temporarty for PRM_HK_NOVATION data. OR dir.AUDIT_NBR LIKE '7.nov%' can be removed after couple months
			--INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_LOB lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			INNER JOIN  EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID AND lob.END_DATE ='12/31/9999'
			WHERE TRX.IRSourceCode IN ('WEBSUR', 'PRMIUM')
		--	and DIR.source_key in (10, 9,11,13,12,5,6,7) -- make sure we don't pick up old Genius audits

			--****************************************************************
			--VAULT HSB UPDATES
			--****************************************************************
			--		UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET 
			--[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,
			--TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			--ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			--ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			--transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			--OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			--[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			--[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			--,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			--,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			--,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			--,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			--,LineOfBusiness   = lob.TRANSACTION_LINE_OF_BUSIN--04/08/2014
			--,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			--,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			--,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			--FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			--INNER JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			--	ON   Replace(DIR.AUDIT_NBR,'.','' )collate database_default = TRX.TransactionID 
			--INNER JOIN  EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID AND lob.END_DATE ='12/31/9999'
			--INNER Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
			--					ON DIR.REV_CD_OID=REV.BE_ID
			--WHERE TRX.IRSourceCode='VAULT'
			--AND DIR.source_key =12
			--And REV.REV_CD_CD IN ( 'VLT_HSB_HSP_FEE', 'VLT_HSB_SLP_FEE', 'VLT_HSB_CP_FEE')
			
			----Second Update from [RS_DIRECT_UNDERWRITING_IN]
			--UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET 
			--[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,
			--TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			--ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			--ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			--transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			--OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			--[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			--[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			--,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			--,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			--,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			--,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			--,LineOfBusiness   = lob.TRANSACTION_LINE_OF_BUSIN--04/08/2014
			--,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			--,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			--,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			--FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			--INNER JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING_IN] DIR
			--	ON Replace(DIR.AUDIT_NBR,'.','' )collate database_default = TRX.TransactionID 
			--INNER JOIN  EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID AND lob.END_DATE ='12/31/9999' 
			--INNER Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
			--					ON DIR.REV_CD_OID=REV.BE_ID
			--WHERE TRX.IRSourceCode='VAULT'
			--AND DIR.source_key =12
			--And REV.REV_CD_CD IN ( 'VLT_HSB_HSP_FEE', 'VLT_HSB_SLP_FEE', 'VLT_HSB_CP_FEE')
			



			--*******************
			--WEBSURE UPR UPDATE
			--*******************
			;
			With CTE as
			(      SELECT 
					   ROW_NUMBER() OVER (PARTITION BY  DIR.DIRECT_MSTR_PLCY_OID, PSD.PLCY_SECT_DET_CD ORDER BY MT_TD.K2PERIOD_OF_TIME Desc) as RowNumb
			,MPD.PLCY_NBR, MT_TD.K2PERIOD_OF_TIME EntryDate, [DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,PSD.PLCY_SECT_DET_CD
			--TransactionASLOB = aslob.transaction_aslob_code,
			,TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			--transactionassuredcode = tass.transaction_assured_code,
			--TransactionBranchCode = MapBranch.ProcedeBranchCode,
			transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			TransactionBranchCode = DIR.TXN_BRCH_OID,
			OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = lob.TRANSACTION_LINE_OF_BUSIN--04/08/2014
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			--INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_LOB lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID AND lob.END_DATE ='12/31/9999'
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			on DIR.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON DIR.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
			LEFT OUTER JOIN   EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 
			ON  PSD.BE_ID = MPD.PLCY_SECT_DET --and MPD.mstr_plcy_cd_3 = 'Not classified at this level'
			WHERE isNull(DIR.PREMIUM,0) != 0
			and DIR.CEDED_MSTR_PLCY_OID ='9033237'
			AND ATP.POLICY_SOURCE ='WEBSURE'
			AND MT_TD.K2PERIOD_OF_TIME>='01/01/2013'
			)

 
			UPDATE TRX SET 
			[DIRECT_MASTER_POLICY] = DIR.[DIRECT_MASTER_POLICY],
			TransactionASLOB = DIR.TransactionASLOB,
			ICP_FLAG = DIR.ICP_FLAG, 
			ICP = ISNULL(DIR.ICP,0.00),
			transactionassuredcode = DIR.transactionassuredcode,
			--TransactionBranchCode = DIR.TransactionBranchCode,
			TransactionBranchCode =ISNULL(b.BE_ID, TRX.TransactionBranchCode) ,-- Use Procede Branch
			OrigBrkrCode = DIR.OrigBrkrCode, 
			[Time_AccountedFromDate] = DIR.[Time_AccountedFromDate], 
			[TotalEarningDays] = DIR.[TotalEarningDays] 
			,[Time_AccountedToDate] = DIR.[Time_AccountedToDate] 
			,EarningsStart = DIR.EarningsStart 
			,EarningsEnd = DIR.EarningsEnd 
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = DIR.LineOfBusiness
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD 
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]		
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN CTE DIR ON  DIR.PLCY_NBR =  TRX.[TransactionRef2] collate database_default	
			AND 'U-'+ RIGHT(DIR.PLCY_SECT_DET_CD,4) collate database_default = TRX.TransactionID 
			AND DIR.LineOfBusiness = TRX.LineOfBusiness collate database_default AND RowNumb =1
			LEFT OUTER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch 
				ON TRX.TransactionBranchCode collate database_default = MapBranch.ProcedeBranchCode
			LEFT OUTER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b 
				ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999' 
			--LEFT OUTER JOIN [EDW_PREPROD].[cognos].[att_branch] b 
			--	ON b.BRANCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999'
			where TRX.IRSourceCode ='WEBSUR'
			and TRX.TransactionID like '%U%'

			
			--*******************
			--VAULT UPR UPDATE
			--*******************
			--;
			     
			--With CTE as
			--(      SELECT 
			-- ROW_NUMBER() OVER (PARTITION BY  DIR.DIRECT_MSTR_PLCY_OID, PSD.PLCY_SECT_DET_CD ORDER BY MT_TD.K2PERIOD_OF_TIME Desc) as RowNumb
			--,RANK() OVER(PARTITION BY  MPD.PLCY_NBR, right(PSD.PLCY_SECT_DET_CD,4) ORDER BY MPD.PLCY_NBR, PSD.PLCY_SECT_DET_CD)  as Rnk
			--,MPD.PLCY_NBR, MT_TD.K2PERIOD_OF_TIME EntryDate, [DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,PSD.PLCY_SECT_DET_CD
			----TransactionASLOB = aslob.transaction_aslob_code,
			--,TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			--ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			--ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			----transactionassuredcode = tass.transaction_assured_code,
			----TransactionBranchCode = MapBranch.ProcedeBranchCode,
			--transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			--TransactionBranchCode = DIR.TXN_BRCH_OID,
			--OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			--[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			--[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			--,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			--,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			--,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			--,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			--,LineOfBusiness   = plob.ProcedeCoverageLineCode--04/08/2014
			--,EDWLineOfBusiness =PLOB.CoverageLineCode
			--,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			--,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			--,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			--FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			----INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_LOB lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			--INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID AND lob.END_DATE ='12/31/9999'
			--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			--on DIR.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			--Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
			--				ON DIR.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			--Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
			--				ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
			--LEFT OUTER JOIN   EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 
			--ON  PSD.BE_ID = MPD.PLCY_SECT_DET --and MPD.mstr_plcy_cd_3 = 'Not classified at this level'
			--LEFT OUTER JOIN DM_DataStandard.Procede.CoverageLineMap   PLOB
			--      ON lob.TRANSACTION_LINE_OF_BUSIN =CoverageLineCode COLLATE SQL_Latin1_General_CP1_CI_AS
			--WHERE isNull(DIR.PREMIUM,0) != 0
			--and DIR.CEDED_MSTR_PLCY_OID ='9033237'
			--AND ATP.POLICY_SOURCE ='VAULT'
			--AND MT_TD.K2PERIOD_OF_TIME>='01/01/2013'  
			--UNION ALL
			--SELECT 
			--ROW_NUMBER() OVER (PARTITION BY  DIR.DIRECT_MSTR_PLCY_OID, PSD.PLCY_SECT_DET_CD ORDER BY MT_TD.K2PERIOD_OF_TIME Desc) as RowNumb
			--,RANK() OVER(PARTITION BY  MPD.PLCY_NBR, right(PSD.PLCY_SECT_DET_CD,4) ORDER BY MPD.PLCY_NBR, PSD.PLCY_SECT_DET_CD)  as Rnk
			--,MPD.PLCY_NBR, MT_TD.K2PERIOD_OF_TIME EntryDate, [DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,PSD.PLCY_SECT_DET_CD
			----TransactionASLOB = aslob.transaction_aslob_code,
			--,TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			--ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			--ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			----transactionassuredcode = tass.transaction_assured_code,
			----TransactionBranchCode = MapBranch.ProcedeBranchCode,
			--transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			--TransactionBranchCode = DIR.TXN_BRCH_OID,
			--OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			--[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			--[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			--,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			--,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			--,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			--,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			--,LineOfBusiness   = plob.ProcedeCoverageLineCode--04/08/2014
			--,EDWLineOfBusiness =PLOB.CoverageLineCode
			--,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			--,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			--,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			--FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING_IN] DIR
			----INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_LOB lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID  
			--INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID AND lob.END_DATE ='12/31/9999'
			--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			--on DIR.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			--Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
			--				ON DIR.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			--Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
			--				ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
			--LEFT OUTER JOIN   EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 

			--ON  PSD.BE_ID = MPD.PLCY_SECT_DET --and MPD.mstr_plcy_cd_3 = 'Not classified at this level'
			--LEFT OUTER JOIN DM_DataStandard.Procede.CoverageLineMap   PLOB 
			--      ON lob.TRANSACTION_LINE_OF_BUSIN =CoverageLineCode COLLATE SQL_Latin1_General_CP1_CI_AS
			--WHERE isNull(DIR.PREMIUM,0) != 0
			--and DIR.CEDED_MSTR_PLCY_OID ='9033237' 
			--AND ATP.POLICY_SOURCE ='VAULT'
			--)
			 
   
 
			--UPDATE TRX SET 
			--[DIRECT_MASTER_POLICY] = DIR.[DIRECT_MASTER_POLICY],
			--TransactionASLOB = DIR.TransactionASLOB,
			--ICP_FLAG = DIR.ICP_FLAG, 
			--ICP = ISNULL(DIR.ICP,0.00),
			--transactionassuredcode = DIR.transactionassuredcode,
			----TransactionBranchCode = DIR.TransactionBranchCode,
			--TransactionBranchCode =ISNULL(b.BE_ID, TRX.TransactionBranchCode) ,-- Use Procede Branch
			--OrigBrkrCode = DIR.OrigBrkrCode, 
			--[Time_AccountedFromDate] = DIR.[Time_AccountedFromDate], 
			--[TotalEarningDays] = DIR.[TotalEarningDays] 
			--,[Time_AccountedToDate] = DIR.[Time_AccountedToDate] 
			--,EarningsStart = DIR.EarningsStart 
			--,EarningsEnd = DIR.EarningsEnd 
			--,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			--,LineOfBusiness   = DIR.EDWLineOfBusiness
			--,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD 
			--,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]		
			--,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	
			--FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			--INNER JOIN CTE DIR ON  DIR.PLCY_NBR =  TRX.[TransactionRef2] collate database_default	
			--AND 'U-'+ RIGHT(DIR.PLCY_SECT_DET_CD,4) collate database_default = TRX.TransactionID 
			--AND DIR.LineOfBusiness = TRX.LineOfBusiness collate database_default AND RowNumb =1 AND Rnk=1
			--LEFT OUTER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch 
			--	ON TRX.TransactionBranchCode collate database_default = MapBranch.ProcedeBranchCode
			--LEFT OUTER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b 
			--	ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999' 
			----LEFT OUTER JOIN [EDW_PREPROD].[cognos].[att_branch] b 
			----	ON b.BRANCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999'
			--where TRX.IRSourceCode ='VAULT'
			--and TRX.TransactionID like '%U%'


			----06/30/2020 temp code to process Vault UPR with incorrect section
			--UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			--SET 
			--DIRECT_MASTER_POLICY ='P1007708473',
			--TransactionASLOB='109023079',
			--ICP_FLAG='Gross',
			--ICP	 =0.00,
			--transactionassuredcode	='P2652544',
			--TransactionBranchCode='212804947',
			--OrigBrkrCode='7085269',
			--Time_AccountedFromDate	='140429',
			--TotalEarningDays=365,
			--Time_AccountedToDate	='126287976',
			--EarningsStart=	'2020-04-19',
			--EarningsEnd	='2021-04-19',
			--BUSINESSTYPECODE	='S',
			--LineOfBusiness	='VLTHCTOTBLANKET',
			--TXN_PROD_DEPT_CD=	'VLTHC',
			--SIGN_LN_PCT	=0.00000000,
			--ACTL_SGN_LN_PCT=0.00000000
			--WHERE IRSourceCode ='VAULT'
			--and TransactionID like '%U-0024%'
			--and [TransactionRef2] = 'HO36592942336-02'
			--and DIRECT_MASTER_POLICY is NULL
		



			--*******************
			--PREMIUM UPR UPDATE
			--*******************
			;
			With CTE as
			(      SELECT 
					   ROW_NUMBER() OVER (PARTITION BY  DIR.DIRECT_MSTR_PLCY_OID, MPD.PLCY_SECT_DET  ORDER BY MT_TD.K2PERIOD_OF_TIME Desc) as RowNumb
			,MPD.PLCY_NBR, MT_TD.K2PERIOD_OF_TIME EntryDate
			,[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID
			,MPD.PLCY_SECT_DET
			--TransactionASLOB = aslob.transaction_aslob_code,
			,TransactionASLOB = DIR.TRANSACTION_ASLOB_OID,
			ICP_FLAG = DIR.TRANSACTIONICPFLAG, 
			ICP = ISNULL(DIR.TRANSACTIONICP,0.00),
			--transactionassuredcode = tass.transaction_assured_code,
			--TransactionBranchCode = MapBranch.ProcedeBranchCode,
			transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			TransactionBranchCode = DIR.TXN_BRCH_OID,
			OrigBrkrCode = DIR.ORIGN_BRKR_OID, --Genius Only
			[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, --Genius Only
			[TotalEarningDays] = DIR.Total_Earnings_Days -- Genius Only
			,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID --Genius Only 04/22/2013
			,EarningsStart = DIR.EARNINGS_START_DATE --Genius Only 04/22/2013
			,EarningsEnd = DIR.EARNINGS_END_DATE --Genius Only 04/22/2013
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = plob.ProcedeCoverageLineCode--04/08/2014
			,EDWLineOfBusiness =PLOB.CoverageLineCode
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --05/02/2014
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]			--06/03/2015 - Genius added
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	--06/03/2015 - Genius added
			,source_key=DIR.source_key
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
			INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob ON DIR.TRANSACTION_LOB_OID COLLATE database_default = lob.BE_ID AND lob.END_DATE ='12/31/9999'
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
				on DIR.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON DIR.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			LEFT OUTER JOIN DM_DataStandard.Procede.CoverageLineMap   PLOB 
			      ON lob.TRANSACTION_LINE_OF_BUSIN =CoverageLineCode COLLATE SQL_Latin1_General_CP1_CI_AS

			WHERE isNull(DIR.PREMIUM,0) != 0
			and DIR.CEDED_MSTR_PLCY_OID ='9033237'
			and DIR.source_key in (5,6,7)
			AND (DIR.TXN_PROD_DEPT_CD IN ('CEAR','P1','PP2','CP1','PP1','CP2'))
			)

 
			UPDATE TRX SET 
			[DIRECT_MASTER_POLICY] = DIR.[DIRECT_MASTER_POLICY],
			TransactionASLOB = DIR.TransactionASLOB,
			ICP_FLAG = DIR.ICP_FLAG, 
			ICP = ISNULL(DIR.ICP,0.00),
			transactionassuredcode = DIR.transactionassuredcode,
			--TransactionBranchCode = DIR.TransactionBranchCode,
			TransactionBranchCode =ISNULL(b.BE_ID, TRX.TransactionBranchCode) ,-- Use Procede Branch
			OrigBrkrCode = DIR.OrigBrkrCode, 
			[Time_AccountedFromDate] = DIR.[Time_AccountedFromDate], 
			[TotalEarningDays] = DIR.[TotalEarningDays] 
			,[Time_AccountedToDate] = DIR.[Time_AccountedToDate] 
			,EarningsStart = DIR.EarningsStart 
			,EarningsEnd = DIR.EarningsEnd 
			,BUSINESSTYPECODE = DIR.BUSINESSTYPECODE
			,LineOfBusiness   = DIR.EDWLineOfBusiness
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD 
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]		
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT]	
			,source_key=DIR.source_key
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN CTE DIR ON  DIR.PLCY_NBR =  TRX.[TransactionRef2] collate database_default	
			AND 'U-'+ RIGHT(DIR.PLCY_SECT_DET,4) collate database_default = TRX.TransactionID 
			AND DIR.LineOfBusiness = TRX.LineOfBusiness collate database_default AND RowNumb =1
			LEFT OUTER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch 
				ON TRX.TransactionBranchCode collate database_default = MapBranch.ProcedeBranchCode
			LEFT OUTER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b 
				ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999' 
			--LEFT OUTER JOIN [EDW_PREPROD].[cognos].[att_branch] b 
			--	ON b.BRANCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999'
			where TRX.IRSourceCode ='PRMIUM'
			and TRX.TransactionID like '%U%'


			
			/********************************************************************/
			/******* OPENBOX UPDATES *******/
			/********************************************************************/
			/* 5. Update OpenBox Policy Info in STG_TDS_Financials_Procede_RI */

			/*5a Use Branch from Procede */
			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			SET	TransactionBranchCode = b.BE_ID
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch 
				ON TRX.TransactionBranchCode collate database_default = MapBranch.ProcedeBranchCode
			INNER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b 
				ON b.TXN_BRCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999' 
			--INNER JOIN [EDW_PREPROD].[cognos].[att_branch] b 
			--	ON b.BRANCH_CD collate database_default = MapBranch.BranchCode and b.end_date = '12/31/9999'
			WHERE TRX.IRSourceCode =  'OBOX'

			/*5b all other columns from direct transaction*/
			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
			SET 
			[DIRECT_MASTER_POLICY] = DIR.DIRECT_MSTR_PLCY_OID,
			TransactionASLOB = '-9999',
			ICP_FLAG = 'Gross', 
			ICP = '0.00',
			transactionassuredcode = DIR.TRANSACTION_ASSURED_OID,
			--TransactionBranchCode = '118107996',--'LLY'
			--TransactionBranchCode = DIR.TXN_BRCH_OID, -- take branch from direct
			OrigBrkrCode = DIR.ORIGN_BRKR_OID, 
			[Time_AccountedFromDate] = DIR.ACCOUNTED_FROM_DAY__OID, 
			[TotalEarningDays] = DIR.Total_Earnings_Days 
			,[Time_AccountedToDate] = DIR.ACCOUNTED_TO_DAY__OID 
			,EarningsStart = DIR.EARNINGS_START_DATE 
			,EarningsEnd = DIR.EARNINGS_END_DATE 
			,PREMIUM_TYPE = DIR.PREMIUM_TYPE --OpenBox only
			,SECTION_STATUS = DIR.SECTION_STATUS --OpenBox only
			,[SIGN_LN_PCT] = DIR.[SIGN_LN_PCT]--OpenBox only
			,[ACTL_SGN_LN_PCT]= DIR.[ACTL_SGN_LN_PCT] --OpenBox only
			,[ACTL_SGN_ORDER_PCT]= DIR.[ACTL_SGN_ORDER_PCT] --OpenBox only
			,SETTLEMENT_ORIG_CURR_OID = DIR.SETTLEMENT_ORIG_CURR_OID --OpenBox only
			,TXN_PROD_DEPT_CD = DIR.TXN_PROD_DEPT_CD --02/05/2015
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] DIR
				ON DIR.AUDIT_NBR + DIR.StatsSecSeq collate database_default = TRX.TransactionID and DIR.CEDED_MSTR_PLCY_OID ='9033237'
			WHERE TRX.IRSourceCode =  'OBOX' 
			
			--Populate Open Box specific column
			UPDATE TRX
			SET
			[TREATY_CLAWBACK] =CASE TRT.[ContractTypeCode] WHEN 'T' THEN [TransactionAmount] ELSE 0.00 END,
			[FAC_CLAWBACK] = CASE TRT.[ContractTypeCode] WHEN 'F' THEN [TransactionAmount] ELSE 0.00 END,
			[TREATY_CLAWBACK_USD]  = CASE TRT.[ContractTypeCode] WHEN 'T' THEN [TransactionAmountUSD] ELSE 0.00 END,
			[FAC_CLAWBACK_USD]  = CASE TRT.[ContractTypeCode] WHEN 'F' THEN [TransactionAmountUSD] ELSE 0.00 END
			FROM   [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			JOIN src_procede_db.dbo.V_Procede_RI_Treaty_FULL TRT
			ON TRX.TREATY_ID = TRT.ContractID
			WHERE TRX.IRSourceCode =  'OBOX' 
			AND TRX.[TransactionTypeCode] = 'CED'

			
			
      -- Set the source_key value
           
      -- All but FirstGen
			UPDATE TRX
			SET TRX.source_key = s.source_key
			FROM   [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
				ON 	TRX.IRSourceCode = 	InwSource.InwardBridgeSource_Procede	
			JOIN insight.dbo.sources s 
				ON source_name  = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1

        --Fgen SG
			--UPDATE TRX
			--SET TRX.source_key = s.source_key
			--FROM   [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			--JOIN insight.dbo.sources s
			--ON 'FGEN SINGAPORE' = s.source_name
			--WHERE TRX.IRSourceCode = 'FIRSTG'
			--AND SUBSTRING(TRX.TransactionID, 1, 1) = '9' 
			
			----Fgen HK
			--UPDATE TRX
			--SET TRX.source_key = s.source_key
			--FROM   [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] TRX
			--JOIN insight.dbo.sources s
			--ON 'FGEN HONG KONG' = s.source_name
			--WHERE TRX.IRSourceCode = 'FIRSTG'
			--AND SUBSTRING(TRX.TransactionID, 1, 1) = '1'
			
			--PREMIUM
			UPDATE [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
		  --SET source_key = SUBSTRING(TransactionID, 1, 1)
			SET source_key = CASE LEFT(TransactionID,1) WHEN 1 THEN  SUBSTRING(TransactionID, 1, 2)
				ELSE  SUBSTRING(TransactionID, 1, 1)END 
			WHERE IRSourceCode = 'PRMIUM' 
			and  TransactionID not like '%U%'

						
			/*Gather info for etl_controller*/				
			SET @vn_rows_processed = ROWCOUNT_BIG()
			SET @vn_last_processed_event_id = SCOPE_IDENTITY()
			SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
			SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
											 @vn_max_event_id)
											 
			SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
					ROLLBACK TRANSACTION ;
				END

			SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

			SET @vs_user_message = 'Error: Updating Procede.STG_TDS_Financials_Procede_RI between '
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

			SET @vs_user_message = ERROR_MESSAGE() ;
			SET @vn_error_severity = ERROR_SEVERITY() ;
			SET @vn_error_state = ERROR_STATE() ;

			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH	

