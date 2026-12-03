-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Get_Dragon_WP_Tran_Data


CREATE Procedure [dbo].[usp_Get_Dragon_WP_Tran_Data]
	(
		@AsAtDate Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: usp_Get_Dragon_WP_Tran_Data
* Description: Gets the UnEarned Premium 
* Input Parameters:	@AsAtDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_UnEarnedPremium_Extract_Data_Test @AsAtDate = 201001
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 02/27/12	Vikram Bade			1.00			Initial Script picked up from Procede.usp_Get_UnEarnedPremium_Extract_AsAt_Data.sql
* 05/16/12	Vikram Bade			1.01			Changing MPD.PLCY_PROD_DEPT_CD  to STG_TRAN.AWLOBCODE and MPD.PLCY_LOB_CD  to STG_TRAN.EDWLOBCODE
* 07/16/13	Vikram Bade			1.02			AWW Updates
* 09/19/13	Vikram Bade			1.03			Added C5MGGL to the where condition
* 06/20/14  Vikram Bade			2.01            Add Program Indicator and Middle Market Property
* 12/22/14  Masha Shtaveman     3.01            AWW - Stand Alone Affiliate
* 04/21/15  Masha Shtaveman     4.01            Add Surety (CSY) Product Line
* 04/21/15  Masha Shtaveman     5.01            Add Reinsurance Designation
* 04/21/16	MAS					6.01			UNION for additional condition for 16 NA Property Net QS 
* 07/13/16  Masha Shtaveman     6.02			Add SWSBDA to the list of included profit centers for NA QS
* 07/21/16  Masha Shtaveman		7.01            Add [Inward_Risk_Limit_Amount]
* 08/19/16  Masha Shtaveman		8.01            UNION for additional condition for 16 Programs CAT
* 01/19/17  MAS					8.02			ADD C1PYP3 for DBA treaty
* Get Coverage from RDU
* 05/05/17 MAS				1.03			NA treaty stop after 5/1/2017 - Inward Risk Effective date criteria added
* 07/20/17 MAS									Add 'C5CCPR', 'C5WTPR' to CAT
* 03/15/22	Brent Dej                                               Earned Premium Project UPR Disable: 22 Programs CAT (by effective date)
* 04/20/22      Brent Dej                                               Earned Premium Project UPR Disable: C1PY
* 04/26/22      Brent Dej                                               Earned Premium Project UPR Disable: 22 Programs CAT (as of May 2022 billing period)
* 05/06/22      Brent Dej                                               Earned Premium Project UPR Disable: All C5 (22 Programs CAT & 16 NA Property Net QS) as of June 2022 billing period
* 01/04/23		MAS					SD-215581       Added Policy Effective Date condition for C2E
* 02/16/23		MAS					1=2 was added for Cyber to disable C2E for Genius and Dragon. 
*									Note: Procedure is not being called for Dragon anymore.
* 02/16/23		MAS					1=2 was added for Cyber to disable C2E. Procedure is not being called anymore.
  02/24/23		KB					Adding hotfix tag for deploy
* 10/01/2024	MAS					SD-301237   - CEAR (LOB BRDIC, BRPROP, BRTERR) (Onshore Construction XOL) 
* 12/02/2024	VlSavchuk			Unused extra sets removed 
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

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

		----  (Onshore Construction XOL) 
			SELECT 
				Convert( [varchar](30),STG_TRAN.CARRIER_ABBREV) Inward_Risk_Corp_ID
				,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
				,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) Inward_Risk_UW_Year
				,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate				
				,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
					When Year(STG_TRAN.POLICY_EXP_DATE) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112),5,4))
					Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112))
				End) Inward_Risk_ExpDate
				,Convert(Varchar(50),STG_TRAN.AWLOBCODE) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
				--,Convert(Varchar(50),isNull(STG_TRAN.EDWLOBCODE,'NOMAP')) Coverage_Line_Code
				,Convert(Varchar(50),isNull(ATL.TRANSACTION_LINE_OF_BUSIN,'NOMAP')) Coverage_Line_Code
				--05062021 
				--,Convert(Varchar(50),isNull(UPPER(RDU.Coverage),'NOMAP')) Coverage_Sub_Line_Code
				,Convert(Varchar(50),isNull(
									UPPER(CASE RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
										WHEN 'D&O' THEN  'DO'
										WHEN 'E&O' THEN  'EO'
										WHEN 'K&R' THEN  'KR'
										WHEN '1STPARTY' THEN   'STPARTY'
										WHEN 'M&A' THEN  'MA'
										WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
										WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
										WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
									ELSE  RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
									END),'NOMAP')
							) Coverage_Sub_Line_Code
				,Convert([varchar](10),ORGCUR.ORIG_CURR_CD) Currency_Code
				,Convert([varchar](50),MPD.RISK_LOC_ST_NAME) Risk_Location_State
				,Convert([varchar](30),MPD.RISK_LOC_ST_CD) EDW_Risk_Location_State_Code
				,Convert([varchar](50),UPPER(MPD.ASSRD_ST)) ASSRD_ST	
				,Convert(Varchar(10),'DRAGON') Transaction_Source
				,Sum(RDU.PREMIUM) Amount
				,RDU.DARWIN_TRX_ID Darwin_Trx_ID
				,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_EFF_DATE,112)) Accounting_Period_Start_Date
				,Convert(Numeric(8,0),
				Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
						When Year(STG_TRAN.Policy_Earnings_End_Date) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112),5,4))
						Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112))
				End) Accounting_Period_End_Date
				,Convert(Varchar(7),Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + '/' + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) AccountingPeriod
				--,MPD.BRANCH_CD EDW_Profit_Center_Code
				,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
				,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE2)) EDW_ReInsuranceDesig2
								,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
						,Convert(Varchar(5),
							Case
								When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								''
							END) as UDF_15_Master_Indicator		
						,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y' Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator
							,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount										
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					Inner Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get the WP from RDU
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					Inner Join EDW_PREPROD.dbo.MAP_TIME MT -- Get the Accounting Period
						on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
					Inner JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get the Original Currency
						on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
					Left Outer Join [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Join to this table to get transaction level Policy Effective Dates.
						on STG_TRAN.DARWIN_TRX_ID = RTRIM(RDU.TRANS_REF2) Collate Latin1_General_CI_AI
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID						
					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET 
						--AWW Table
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD						
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
					Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID						
				Where
					Convert(Int,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) < @AsAtDate
					--And RDU.audit_nbr IN (select audit_nbr from #temp) --09/30/2020
					And 
					( Convert(Varchar(50),isNull(ATL.TRANSACTION_LINE_OF_BUSIN,'NOMAP')) in ('GMIBR'))
					AND 
					(Convert(Varchar(50),STG_TRAN.AWLOBCODE) = 'CEAR') --Product Line
					And isNull(RDU.PREMIUM,0) != 0
					--And isNull(RDU.PREMIUM,0) = STG_TRAN.PREMAMT
					And isNull(RDU.Coverage,'NOMAP')=	STG_TRAN.COVERAGE Collate Latin1_General_CI_AI
					AND STG_TRAN.DARWIN_TRX_ID is NOT NULL
					AND RDU.DIRECT_MSTR_PLCY_OID Like 'D%' -- Filter only Dragon Data.
					And PSD.END_DATE = '12/31/9999'
					
				Group by
						Convert(Varchar(24),MPD.PLCY_NBR) 
						,STG_TRAN.CARRIER_ABBREV 
						,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) 
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) 				
						,Convert(Varchar(50),STG_TRAN.AWLOBCODE) 
						,Convert(Varchar(50),isNull(ATL.TRANSACTION_LINE_OF_BUSIN,'NOMAP')) 
						--,Convert(Varchar(50),isNull(UPPER(RDU.Coverage),'NOMAP')) 
						,Convert(Varchar(50),isNull(
									UPPER(CASE RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
										WHEN 'D&O' THEN  'DO'
										WHEN 'E&O' THEN  'EO'
										WHEN 'K&R' THEN  'KR'
										WHEN '1STPARTY' THEN   'STPARTY'
										WHEN 'M&A' THEN  'MA'
										WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
										WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
										WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
									ELSE  RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
									END),'NOMAP')
							) 
						,ORGCUR.ORIG_CURR_CD 
						,MPD.RISK_LOC_ST_NAME 
						,Convert([varchar](30),MPD.RISK_LOC_ST_CD)
						,UPPER(MPD.ASSRD_ST) 	
						,RDU.DARWIN_TRX_ID 
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_EFF_DATE,112)) 
						,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + '/' + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2) 	
						,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
							When Year(STG_TRAN.POLICY_EXP_DATE) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112),5,4))
							Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EXP_DATE,112))
						End)
						,Convert(Numeric(8,0),
						Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(STG_TRAN.Policy_Earnings_End_Date) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112))
						End)
						,ATB.TXN_BRCH_CD
						,ATP.AwwFlag,ATP.MasterAffiliateFlag,APAE.Affiliate_Branch_CD
						,Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER))
						,Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM))
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) 
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE2))
						,PSD.OCC_LIMIT  
	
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
