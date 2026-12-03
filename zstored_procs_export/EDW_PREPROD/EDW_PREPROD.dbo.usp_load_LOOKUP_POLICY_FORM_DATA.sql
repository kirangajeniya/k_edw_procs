-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_FORM_DATA


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_POLICY_FORM_DATA]

/********************************************************************************************************************************
**		
**		Name:	usp_load_LOOKUP_POLICY_FORM_DATA
**		Desc:	This proc finds and prepares Policy & Premium data to be used by Product Premium Reports for Legal (Wes)
**
**		Date:	    Author:            Description:
**		----------	-----------------  ---------------------------------------
**		02/18/2024	Parag T			   Initial version.  
**		09/05/2024	Pratik P		   Opt version.  	
**		01/13/2025	Parag T			   Fixes for Previous Premium population from previous report run	
**
**	------------Steps
**
**	1. Add Policy Form Code Static data as taken from Legal (with minor manual tweaks as per Excel) - [#temp_LOOKUP_POLICY_FORM_MASTER]
**	2. Get minimal columns matching all policy forms from Legal (total rows from 2020 = 1,220,509)
**		Starting with policy inception date @StartDate (now=2020=2487=1:06mins, go-live=2022, if run auto quarterly today=3 months back) - [#tempPf1]
**	----3. Update outliers e.g. 01/23 instead of (01/23) ---removed step
**	4. Get all other policy detail columns (non-zero premium) - 5655 rows=56 secs - [#temp_LOOKUP_POLICY_FORM_DATA_TEMP]
**	5. Aggregate at transaction type level to use for Tab 3 for respective year = 3065 rows - #temp_LOOKUP_POLICY_FORM_DATA
**	6. Delete zero premium sum records (no point keeping as they would not contribute to the total premium anyways) - #temp_LOOKUP_POLICY_FORM_DATA
**	7. Aggregate data for Tab1 & Tab 2. Add policy forms not found data for Tab 4. Add this as data-sets into same temp table #temp_LOOKUP_POLICY_FORM_DATA 
**	8. Prepared data for all actual reports - #temp_LOOKUP_POLICY_FORM_DATA
**
****************** Logs from sample run - total run time - 3-5 mins
**
** [EDW_PREPROD].[dbo].usp_load_LOOKUP_POLICY_FORM_DATA
** Started @2025-08-27 15:53:26.3578745
** @StartDate: 2020-01-01
** @EndDate: 2025-08-27 19:53:26
** Completed Step 1 - Created Policy Form master list :: RowCount=170 :: 2025-08-27 15:53:26.3729361
** Completed Step 2 - Fetched minimal columns FROM MAP_POLICY_DIRECT matching Policy Form master list :: RowCount=4432::2025-08-27 15:55:16.2881347
** Completed Step 4 - Fetched all remaining columns from MAP_POLICY_DIRECT & policy form master list :: RowCount=10297 :: 2025-08-27 15:56:03.8065406
** Completed Step 5 - Aggregated Policies by Transaction Type :: RowCount=5537 :: 2025-08-27 15:56:04.1446821
** Completed Step 7 - Aggregated Policy form code/name data :: RowCount=138 :: 2025-08-27 15:56:04.2747359
** Completed Step 8 - Prepared all product premium reports data :: RowCount=5675 :: 2025-08-27 15:56:04.2747359
** Completed Step 9 - Added data to table [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] :: RowCount=5675 :: 2025-08-27 15:56:04.7427251
** Completed Step 10 - Total rows in PPR data table [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] :: RowCount=112917 :: 2025-08-27 15:56:04.7612004
** Ended @2025-08-27 15:56:04.7612004
** Completion time: 2025-08-27T15:56:04.9846470-04:00
** 
*****************************************************************************************************************************/
(
	@StartDate  DATE = NULL,
	@EndDate    DATETIME = NULL
)
AS

	SET NOCOUNT ON;
    SET XACT_ABORT ON;

	----------------------------------------------------------------------------------------------------------------------------------------------
	--SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
	SET ANSI_WARNINGS OFF;

	/*------For standard ETL controller logging------*/
	DECLARE @vs_process_name VARCHAR(100),
		@vn_last_processed_event_id BIGINT,
		@vn_max_event_id BIGINT,
		@vdt_process_start_datetime DATETIME,

		@vdt_process_end_datetime DATETIME,
		@vn_rows_processed BIGINT,
		@vdt_data_datetime DATETIME,
		@vs_user_message VARCHAR(8000),
		@vn_error INT,
		@vn_error_severity INT,
		@vn_error_state INT,
		@vs_object_name VARCHAR(50);

	SET @vn_error = 0;
	SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
	SET @vn_rows_processed = 0;
	SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;
	--------------

	BEGIN TRY
		BEGIN TRANSACTION;

		---[todo] comment declare before proc creation (used for selective inline execution) 
		--declare @StartDate  DATE = NULL			
		--declare @EndDate    DATETIME = NULL	
		IF (@StartDate IS NULL) SET @StartDate  = '2020-01-01';
		IF (@EndDate IS NULL) SET @EndDate    = GETUTCDATE();

		PRINT '[EDW_PREPROD].[dbo].usp_load_LOOKUP_POLICY_FORM_DATA'
		PRINT 'Started @' + cast(SYSDATETIME() as varchar)
		PRINT '@StartDate: ' + convert(varchar(25), @StartDate, 120)
		PRINT '@EndDate: ' + convert(varchar(25), @EndDate, 120)

		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_MASTER]')	IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_MASTER] END 
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_DATA_TEMP]')	IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] END 
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_DATA]')		IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_DATA] END 
		IF OBJECT_ID('tempdb..[#tempPf1]')				IS NOT NULL BEGIN DROP TABLE [#tempPf1] END 
		IF OBJECT_ID('tempdb..[#tempControlTable]')		IS NOT NULL BEGIN DROP TABLE [#tempControlTable] END 

		------temp table to hold master list data for policy forms 
		--truncate table [#temp_LOOKUP_POLICY_FORM_MASTER]
		CREATE TABLE [#temp_LOOKUP_POLICY_FORM_MASTER] (
			Policy_Form_Code_As_Is	varchar(255) COLLATE Latin1_General_CI_AI,		---COLLATE Latin1_General_CI_AI required to join with MAP_POLICY_DIRECT
			Policy_Form_Code		varchar(255) COLLATE Latin1_General_CI_AI,
			Policy_Form_Code_To		varchar(255) COLLATE Latin1_General_CI_AI,
			Policy_Form_Name		varchar(255) COLLATE Latin1_General_CI_AI,
			Policy_Form_Year		smallint,
			DateCreated				datetime default getutcDate(),
			DateModified			datetime default getutcDate(),
			UserName				varchar(100) default CURRENT_USER,
			isDeleted				bit default 0
		);
		CREATE NONCLUSTERED INDEX IX_PPR_TMP_1_tempLookupPolicyForm ON [#temp_LOOKUP_POLICY_FORM_MASTER] (Policy_Form_Code); 
		CREATE NONCLUSTERED INDEX IX_PPR_TMP_2_tempLookupPolicyForm ON [#temp_LOOKUP_POLICY_FORM_MASTER] (Policy_Form_Year); 

		------temp table to hold data for all product premium reports
		--truncate table #temp_LOOKUP_POLICY_FORM_DATA
		CREATE TABLE [#temp_LOOKUP_POLICY_FORM_DATA] (
			ReportRunId					smallint,
			Policy_Source				varchar(50),
			Product_Department_Name		varchar(255),
			LOB							varchar(255),
			Insurer_Legal_Name			varchar(255),
			Insurer_Code				varchar(255),
			Inception_Date				datetime,
			Previous_Premium_USD		decimal(38,2),
			Premium_USD					decimal(38,2),
			Policy_Form_Code			varchar(255) COLLATE Latin1_General_CI_AI,
			Policy_Form_Name			varchar(255) COLLATE Latin1_General_CI_AI,
			Policy_Form_Code_As_Is		varchar(255),
			Policy_Number				varchar(255),
			Branch						varchar(255),
			Underwriter_Name			varchar(255),
			Transaction_Type			varchar(255),
			Policy_Form_Year			int,
			Report_Type					tinyint,	----1=Tab1 (total premium by policy form name), 2=Tab2 (total premium by policy form code), 3=Tab3 (policy detail), 4=Tab4 (policy forms not found)
			Policy_Count				int,		----only for the aggregate reports
			DateCreated					datetime default getutcDate(),		----standard columns
			DateModified				datetime default getutcDate(),
			UserName					varchar(100) default CURRENT_USER,
			isDeleted					bit default 0
		);  
		CREATE NONCLUSTERED INDEX IX_PTRRP_tempPolicies ON [#temp_LOOKUP_POLICY_FORM_DATA] (Policy_Source, Policy_Form_Code);

		--------1. Copy Policy Form Static data from real Policy Form code master table into temp table

		INSERT INTO [#temp_LOOKUP_POLICY_FORM_MASTER] (Policy_Form_Code_As_Is, Policy_Form_Code, Policy_Form_Code_To, Policy_Form_Name, Policy_Form_Year)
		SELECT trim(Policy_Form_Code_As_Is), trim(Policy_Form_Code), trim(Policy_Form_Code_To), trim(Policy_Form_Name), Policy_Form_Year
		FROM [EDW_PREPROD].[dbo].LOOKUP_PPR_POLICY_FORM_MASTER (nolock)

		-----[1/13/2025] - change - added new logic to massage/cleanup/add to the policy form data in temp table in the proc itself instead of the input spreadsheet
		-----This is required to match with some policy_form_codes in map_policy_direct that for some reason, have values w/o the () e.g. 02/24 instead of (02/24)

		----------select * from [#temp_LOOKUP_POLICY_FORM_MASTER] (nolock) order by Policy_Form_Code
		---keep a copy of existing input Policy_Form_Codes with () e.g. (12/24) in Policy_Form_Code_To column
		update [#temp_LOOKUP_POLICY_FORM_MASTER] set Policy_Form_Code_To = Policy_Form_Code

		---insert a clone of existing records, with Policy_Form_Code w/o the () e.g. 12/24 and Policy_Form_Code_To = the original one with () e.g. (12/24)
		insert into [#temp_LOOKUP_POLICY_FORM_MASTER] (Policy_Form_Code_As_Is, Policy_Form_Code, Policy_Form_Code_To, Policy_Form_Name, Policy_Form_Year)
		select Policy_Form_Code_As_Is, replace(replace(Policy_Form_Code, '(', ''), ')', ''), Policy_Form_Code, Policy_Form_Name, Policy_Form_Year
		from [#temp_LOOKUP_POLICY_FORM_MASTER] (nolock)
		where Policy_Form_Code_As_Is like '%(%'
		------------

		-----
		DECLARE @rowcount INT = 0;
		SELECT @rowcount = COUNT(1) FROM [#temp_LOOKUP_POLICY_FORM_MASTER];
		PRINT 'Completed Step 1 - Created Policy Form master list :: RowCount=' + CAST(@rowcount AS VARCHAR) + ' :: ' + CAST(SYSDATETIME() AS VARCHAR);

		--------2. Fetch minimal columns FROM MAP_POLICY_DIRECT matching Policy Form code master list - 1-4 mins

		---[todo] comment before proc creation (only for selective inline execution) 
		/*
		declare @StartDate  DATE = NULL			
		declare @EndDate    DATETIME = NULL		
		IF (@StartDate IS NULL) SET @StartDate  = '2020-01-01';
		IF (@EndDate IS NULL) SET @EndDate    = GETUTCDATE();
		--*/

		SELECT DISTINCT mpd.PLCY_NBR, mpd.PLCY_FORM_NAME AS PLCY_FORM_NAME					---[1/13/2025] mpd.PLCY_FORM_NAME is actually the policy form code
		INTO [#tempPf1]
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd	(nolock)								---[1/13/2025] change - changed to actual table instead of the expensive view, added nolock
		INNER JOIN [#temp_LOOKUP_POLICY_FORM_MASTER] tm (nolock) ON mpd.PLCY_FORM_NAME = tm.Policy_Form_Code  ---[1/13/2025] b.Policy_Form_Code now factors in both variations of policy_form_code with and w/o () e.g. (12/24) and 12/24
		INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rsdu (nolock) ON mpd.BE_ID = rsdu.DIRECT_MSTR_PLCY_OID	---[1/13/2025] change - added RSDU join to improve performance by further narrowing down initial dataset 
		WHERE 
		rsdu.PREMIUMUSD <> 0																---[1/13/2025] change - added RSDU.PREMIUMUSD where clause to improve performance by further narrowing down initial dataset 
		AND mpd.INCEPT__1 >= @StartDate --AND mpd.INCEPT__1 < @EndDate						---fetch policies incepted during given date range --[4/4/2025] updated to remove enddate condition as there are policies with near future inception dates	

		----index to make subsequent lookups faster
		CREATE NONCLUSTERED INDEX IX_PTRRP_tempPf1 ON [#tempPf1] (PLCY_NBR);

		SELECT @rowcount = COUNT(1) FROM [#tempPf1]
		PRINT 'Completed Step 2 - Fetched minimal columns FROM MAP_POLICY_DIRECT matching Policy Form master list :: RowCount=' + CAST(@rowcount AS VARCHAR) + '::' + CAST(SYSDATETIME() AS VARCHAR)

		----select * from [#tempPf1] (nolock) where PLCY_FORM_NAME like 'DOAU 00002 200%' order by plcy_nbr

		/*
		-----[1/13/2025] change - interim step commented out as not required anymore
		UPDATE t
		SET t.PLCY_FORM_NAME = tmb.Policy_Form_Code_To
		FROM [#tempPf1] t
		INNER JOIN [#temp_LOOKUP_POLICY_FORM_MASTER] tmb ON t.PLCY_FORM_NAME = tmb.Policy_Form_Code
		WHERE ISNULL(tmb.Policy_Form_Code_To,'') <> ''

		----------  
		SELECT @rowcount = @@rowcount
		PRINT 'Completed Step 3 - Updated outliers without brackets::RowCount=' + CAST(@rowcount AS VARCHAR) + '::' + cast(SYSDATETIME() AS VARCHAR);
		*/

		--------4. Get all other policy detail columns (non-zero premium) - 1-2 mins
		SELECT * into [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] FROM [#temp_LOOKUP_POLICY_FORM_DATA];

		--delete from [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] 
		INSERT INTO [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] (
					Policy_Source,
					Product_Department_Name,
					LOB,
					Insurer_Legal_Name,
					Insurer_Code,
					Inception_Date,
					Premium_USD,
					Policy_Form_Code,
					Policy_Form_Name,
					Policy_Form_Code_As_Is,
					Policy_Number,
					Branch,
					Underwriter_Name,
					Transaction_Type,
					Policy_Form_Year,
					Report_Type
				)
				SELECT
				trim(mpd.policy_source), 
				trim(mpd.PLCY_PROD_DEPT_NAME), 
				trim(mpd.PLCY_LOB_NAME), 
				trim(mpd.INSRD_LEGAL_NM),	
				trim(mpd.INSRD_CD),
				mpd.INCEPT__1,
				rsdu.PREMIUMUSD,
				trim(mpd.PLCY_FORM_NAME),			---[1/13/2025] change - changed to take column from actual mpd table
				trim(tmb.Policy_Form_Name),			---[1/13/2025] this is the policy form name, taken from our static master table
				tmb.Policy_Form_Code_As_Is,
				trim(mpd.PLCY_NBR),
				trim(mpd.BRANCH_NAME),
				trim(mpd.UW_NAME),
				trim(mpt.TXN_TYPE_NAME), 
				tmb.Policy_Form_Year, 3
				FROM 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd (nolock)						---[1/13/2025] change - changed to actual table instead of the expensive EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW view, also added nolock for all tables
				INNER JOIN [#tempPf1] t (nolock) ON mpd.PLCY_NBR = t.PLCY_NBR		---[1/13/2025] only for matched policy numbers
				INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW apsd (nolock) ON mpd.PLCY_SECT_DET = apsd.BE_ID	---[1/13/2025] remaining table joins as taken from current report process
				INNER JOIN EDW_PREPROD.dbo.ATT_COV_EDW coguda02 (nolock) ON mpd.COV = coguda02.BE_ID
				INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rsdu (nolock) ON mpd.BE_ID = rsdu.DIRECT_MSTR_PLCY_OID ---[1/13/2025] PREMIUMUSD comes from here
				INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mpt (nolock) ON rsdu.TXN_TYPE_OID = mpt.BE_ID
				INNER JOIN [#temp_LOOKUP_POLICY_FORM_MASTER] tmb (nolock) ON t.PLCY_FORM_NAME = tmb.Policy_Form_Code ---[1/13/2025] join with both variations of policy_form_code with and w/o () e.g. (12/24) and 12/24 - to pick up all available matching policies from map_policy_direct
				WHERE rsdu.PREMIUMUSD <> 0											---[1/13/2025] narrow down the dataset by removing rows with PREMIUMUSD = 0 as they have no impact on the aggregated totals

		----------
		----select * from [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] (nolock) where Policy_Form_Code like 'DOAU 00002 200%' order by Policy_Number

		----before going on to aggregation, update any outlier policy_form_codes w/o () with corresponding policy_form_code_to data that is with the ()
		-------------select * from [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] (nolock) where Policy_Form_Code not like '%(%'
		update t
		set t.Policy_Form_Code = tmb.Policy_Form_Code_To
		--select *
		from [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] t
		inner join [#temp_LOOKUP_POLICY_FORM_MASTER] tmb (nolock) ON t.Policy_Form_Code = tmb.Policy_Form_Code
		where t.Policy_Form_Code not like '%(%'

		--select * from [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] (nolock) where Policy_Form_Code like 'DOAU 00002 200%' order by Policy_Number

		select @rowcount = count(1) from [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] 
		PRINT 'Completed Step 4 - Fetched all remaining columns from MAP_POLICY_DIRECT & policy form master list :: RowCount=' + cast(@rowcount as varchar) + ' :: ' + cast(SYSDATETIME() as varchar)

		--------5. Aggregate at transaction type level to use for Tab 3 for respective year = 3065 rows - #temp_LOOKUP_POLICY_FORM_DATA
		---[1/13/2025] policy_form_codes will all be with () e.g. (12/24)
		insert into [#temp_LOOKUP_POLICY_FORM_DATA] (
			Policy_Source,
			Product_Department_Name,
			LOB,
			Insurer_Legal_Name,
			Insurer_Code,
			Inception_Date,
			Premium_USD,
			Policy_Form_Code,
			Policy_Form_Name,
			Policy_Form_Code_As_Is,
			Policy_Number,
			Branch,
			Underwriter_Name,
			Transaction_Type,
			Policy_Form_Year,
			Report_Type
		)
		select 
			Policy_Source,
			Product_Department_Name,
			LOB,
			Insurer_Legal_Name,
			Insurer_Code,
			Inception_Date,
			sum(Premium_USD) as Premium_USD,
			Policy_Form_Code,
			Policy_Form_Name,
			Policy_Form_Code_As_Is,
			Policy_Number,
			Branch,
			Underwriter_Name,
			Transaction_Type,
			Policy_Form_Year,
			Report_Type
		from 
			[#temp_LOOKUP_POLICY_FORM_DATA_TEMP] 
		group by 
			Policy_Source,
			Product_Department_Name,
			LOB,
			Insurer_Legal_Name,
			Insurer_Code,
			Inception_Date,
			Policy_Form_Code,
			Policy_Form_Name,
			Policy_Form_Code_As_Is,
			Policy_Number,
			Branch,
			Underwriter_Name,
			Transaction_Type,
			Policy_Form_Year,
			Report_Type
	
		----------
		select @rowcount = count(1) from [#temp_LOOKUP_POLICY_FORM_DATA] 
		PRINT 'Completed Step 5 - Aggregated Policies by Transaction Type :: RowCount=' + cast(@rowcount as varchar) + ' :: ' + cast(SYSDATETIME() as varchar)

		--select * from [#temp_LOOKUP_POLICY_FORM_DATA] (nolock) where Policy_Form_Code like 'DOAU 00002 200%'  order by Policy_Number

		--------7. Aggregate data for Tab1 & Tab 2. Add policy forms not found data for Tab 4. Add this as data-sets into same temp table #temp_LOOKUP_POLICY_FORM_DATA 

		----Tab 1 - all years - Sum(Premium) by Policy Form Name 
		INSERT INTO [#temp_LOOKUP_POLICY_FORM_DATA] (Policy_form_year, Policy_Source, Policy_Form_Name, Premium_USD, Policy_Count, Report_Type)
		SELECT 
		Policy_form_year, Policy_Source, Policy_Form_Name, sum(Premium_USD), count(1), 1
		FROM [#temp_LOOKUP_POLICY_FORM_DATA] 
		WHERE report_type = 3		
		GROUP BY Policy_form_year, Policy_Source, Policy_Form_Name

		----Tab 2 - all years - Sum(Premium) by Policy Form Code
		INSERT INTO [#temp_LOOKUP_POLICY_FORM_DATA] (Policy_form_year, Policy_Source, Policy_Form_Name, Policy_Form_Code_As_Is, Policy_Form_Code, Product_Department_Name, LOB, Insurer_Legal_Name, Premium_USD, Policy_Count, Report_Type)
		SELECT 
		Policy_form_year, Policy_Source, Policy_Form_Name, Policy_Form_Code_As_Is, Policy_Form_Code, Product_Department_Name, LOB, Insurer_Legal_Name, sum(Premium_USD), count(1), 2
		FROM [#temp_LOOKUP_POLICY_FORM_DATA] 
		WHERE report_type = 3		
		GROUP BY Policy_form_year, Policy_Source, Policy_Form_Name, Policy_Form_Code_As_Is, Policy_Form_Code, Product_Department_Name, LOB, Insurer_Legal_Name

		----Tab 4 - all years - policy forms never used (or not found)
		INSERT INTO [#temp_LOOKUP_POLICY_FORM_DATA] (Policy_form_year, Policy_Form_Name, Policy_Form_Code_As_Is, Policy_Form_Code, Report_Type)
		SELECT distinct
		tmb.Policy_Form_Year, tmb.Policy_Form_Name, tmb.Policy_Form_Code_As_Is, tmb.Policy_Form_Code, 4	
		FROM [EDW_PREPROD].[dbo].LOOKUP_PPR_POLICY_FORM_MASTER tmb (nolock)	---[1/13/2025] use original table with policy form codes with ()
		WHERE tmb.Policy_Form_Code not in
		(
			SELECT distinct Policy_Form_Code 
			FROM [#temp_LOOKUP_POLICY_FORM_DATA] t 
			WHERE t.report_type = 3		---policy detail
			and t.Policy_Form_Code = tmb.Policy_Form_Code
		)

		----------
		SELECT @rowcount = count(1) FROM [#temp_LOOKUP_POLICY_FORM_DATA]  WHERE Report_Type <> 3
		PRINT 'Completed Step 7 - Aggregated Policy form code/name data :: RowCount=' + cast(@rowcount as varchar) + ' :: ' + cast(SYSDATETIME() as varchar)

		/*
		----*******-not required in prod as data would be fetched by the cognos reports from the real table using queries similar to ones below
		--------8. Queries to generate all actual reports - #temp_LOOKUP_POLICY_FORM_DATA
		---loop and call query for each tab for given year

		select distinct Policy_form_year
		into [#tempControlTable] 
		from [#temp_LOOKUP_POLICY_FORM_DATA] 
		order by Policy_form_year 

		declare @Policy_form_year int

		while exists (select * from [#tempControlTable] )
		begin

			select @Policy_form_year = (select top 1 Policy_form_year
										   from [#tempControlTable] 
										   order by Policy_form_year asc)

			----------Call queries for 4 tabs for a given Policy_form_year

			----Tab 1 - Sum(Premium) by Policy Form Name
			select 
			Policy_form_year, Policy_Source, Policy_Form_Name, Premium_USD as 'Total_Premium_USD', Policy_Count
			from [#temp_LOOKUP_POLICY_FORM_DATA] 
			where report_type = 1 and policy_form_year = @Policy_form_year
			order by Policy_form_year, Policy_Source, Policy_Form_Name

			----Tab 2 - Sum(Premium) by Policy Form Code
			select 
			Policy_form_year, Policy_Source, Policy_Form_Name, Policy_Form_Code_As_Is as 'Policy_Form_Code', Product_Department_Name, LOB, Insurer_Legal_Name, Premium_USD as 'Total_Premium_USD', Policy_Count
			from [#temp_LOOKUP_POLICY_FORM_DATA] 
			where report_type = 2 and policy_form_year = @Policy_form_year
			order by Policy_form_year, Policy_Source, Policy_Form_Name, Policy_Form_Code_As_Is, Product_Department_Name, LOB, Insurer_Legal_Name

			----Tab 3 - All Policies Detail w/Sum(Premium) by Transaction_Type
			select Policy_Form_Year, Policy_Source, Product_Department_Name, LOB, Insurer_Legal_Name, Insurer_Code, Inception_Date, Premium_USD, Policy_Form_Code, Policy_Form_Name, Policy_Number, Branch, Underwriter_Name, Transaction_Type	
			from [#temp_LOOKUP_POLICY_FORM_DATA]  
			where report_type = 3 and policy_form_year = @Policy_form_year
			order by policy_form_year, inception_date, policy_number, transaction_type

			----Tab 4 - policy forms never used (or not found)
			select Policy_Form_Year, Policy_Form_Name, Policy_Form_Code  
			from [#temp_LOOKUP_POLICY_FORM_DATA]  
			where report_type = 4 and policy_form_year = @Policy_form_year
			order by policy_form_year, policy_form_name, policy_form_code

			---------------------------

			delete [#tempControlTable] 
			where Policy_form_year = @Policy_form_year

		end
		*/

		----------
		select @rowcount = count(1) from [#temp_LOOKUP_POLICY_FORM_DATA]  
		PRINT 'Completed Step 8 - Prepared all product premium reports data :: RowCount=' + cast(@rowcount as varchar) + ' :: ' + cast(SYSDATETIME() as varchar)

		--------------------------Step 9
		/*
		9.1 - Update current data-set with max reportrunid + 1
		9.2 - Join with previous reportrunid data-set and update previous premium
		*/

		--select * from [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] 

		declare @PrevReportRunId tinyint = (select max(ReportRunId) from [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] )
		IF (@PrevReportRunId IS NULL) 
		BEGIN
			SET @PrevReportRunId = 0
		END
		declare @CurrReportRunId tinyint = @PrevReportRunId + 1

		---9.1 - Update current data-set with max reportrunid + 1
		update [#temp_LOOKUP_POLICY_FORM_DATA] set ReportRunId = @CurrReportRunId

		---9.2 - Join with previous reportrunid data-set and update previous premium for report-type 1 (by form name)
		--select t.Previous_Premium_USD, t1.Premium_USD
		update t set t.Previous_Premium_USD = t1.Premium_USD
		from [#temp_LOOKUP_POLICY_FORM_DATA] t 
		inner join [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] t1  on 
			t.report_type = t1.report_type
			and t.Policy_Form_Year = t1.Policy_Form_Year
			and t.Policy_Source collate SQL_Latin1_General_CP1_CI_AS = t1.Policy_Source collate SQL_Latin1_General_CP1_CI_AS 
			and t.Policy_Form_Name collate SQL_Latin1_General_CP1_CI_AS = t1.Policy_Form_Name collate SQL_Latin1_General_CP1_CI_AS 
		where t1.ReportRunId = @PrevReportRunId
		and t1.report_type = 1

		---9.3 - Join with previous reportrunid data-set and update previous premium for report-type 2 (by form code)
		update t set t.Previous_Premium_USD = t1.Premium_USD
		from [#temp_LOOKUP_POLICY_FORM_DATA] t 
		inner join [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] t1  on 
			t.report_type = t1.report_type
			and t.Policy_Form_Year = t1.Policy_Form_Year
			and t.Policy_Source collate SQL_Latin1_General_CP1_CI_AS = t1.Policy_Source collate SQL_Latin1_General_CP1_CI_AS 
			and t.Policy_Form_Name collate SQL_Latin1_General_CP1_CI_AS = t1.Policy_Form_Name collate SQL_Latin1_General_CP1_CI_AS 
			and t.Policy_Form_Code collate SQL_Latin1_General_CP1_CI_AS = t1.Policy_Form_Code collate SQL_Latin1_General_CP1_CI_AS 
			and t.Product_Department_Name collate SQL_Latin1_General_CP1_CI_AS = t1.Product_Department_Name collate SQL_Latin1_General_CP1_CI_AS 
			and t.LOB collate SQL_Latin1_General_CP1_CI_AS = t1.LOB collate SQL_Latin1_General_CP1_CI_AS 
			and t.Insurer_Legal_Name collate SQL_Latin1_General_CP1_CI_AS = t1.Insurer_Legal_Name collate SQL_Latin1_General_CP1_CI_AS 
		where t1.ReportRunId = @PrevReportRunId
		and t1.report_type = 2

		-------------9. Also insert in a real table for the cognos reports to pick up from 

		---Do own housekeeping - delete oldest data prior to 12 months from main table
		delete from [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] where datecreated <=  DATEADD(MONTH, -12, GETUTCDATE())

		insert into [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] (
			ReportRunId,
			Policy_Source,
			Product_Department_Name,
			LOB,
			Insurer_Legal_Name,
			Insurer_Code,
			Inception_Date,
			Previous_Premium_USD,
			Premium_USD,
			Policy_Form_Code,
			Policy_Form_Name,
			Policy_Form_Code_As_Is,
			Policy_Number,
			Branch,
			Underwriter_Name,
			Transaction_Type,
			Policy_Form_Year,
			Report_Type,
			Policy_Count
		)
		select 
			ReportRunId,					
			Policy_Source,
			Product_Department_Name,
			LOB,
			Insurer_Legal_Name,
			Insurer_Code,
			Inception_Date,
			Previous_Premium_USD,
			Premium_USD,
			Policy_Form_Code,
			Policy_Form_Name,
			Policy_Form_Code_As_Is,
			Policy_Number,
			Branch,
			Underwriter_Name,
			Transaction_Type,
			Policy_Form_Year,
			Report_Type,
			Policy_Count
		from 
			[#temp_LOOKUP_POLICY_FORM_DATA] 
		-------------

		/*------Gather info for etl_controller------*/
		SET @vn_rows_processed = ROWCOUNT_BIG();
		SET @vn_last_processed_event_id = SCOPE_IDENTITY();
		-----

		select @rowcount = count(1) from [#temp_LOOKUP_POLICY_FORM_DATA]
		PRINT 'Completed Step 9 - Added data to table [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] :: RowCount=' + cast(@rowcount as varchar) + ' :: ' + cast(SYSDATETIME() as varchar)

		select @rowcount = count(1) from [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA]  
		PRINT 'Completed Step 10 - Total rows in PPR data table [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] :: RowCount=' + cast(@rowcount as varchar) + ' :: ' + cast(SYSDATETIME() as varchar)

		---cleanup
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_MASTER]')	IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_MASTER] END 
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_DATA_TEMP]')	IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] END 
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_DATA]')		IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_DATA] END 
		IF OBJECT_ID('tempdb..[#tempPf1]')				IS NOT NULL BEGIN DROP TABLE [#tempPf1] END 
		IF OBJECT_ID('tempdb..[#tempControlTable]')		IS NOT NULL BEGIN DROP TABLE [#tempControlTable] END 

		PRINT 'Ended @' + cast(SYSDATETIME() as varchar)

		----------------------------------------------------------------------------------------------------------------------------------------------

		/*------Gather info for etl_controller------*/
		--SET @vn_rows_processed = ROWCOUNT_BIG();
		--SET @vn_last_processed_event_id = SCOPE_IDENTITY();
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

		SELECT @vdt_data_datetime = (
				SELECT sql_date
				FROM ETL.dbo.day
				WHERE today = 1
				);

		/*------Update etl_controller------*/
		EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error,
			@ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id;

		COMMIT TRANSACTION;

	END TRY

	BEGIN CATCH
		IF @@TRANCOUNT > 0
			ROLLBACK TRANSACTION;

		---cleanup
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_MASTER]')	IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_MASTER] END 
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_DATA_TEMP]')	IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_DATA_TEMP] END 
		IF OBJECT_ID('tempdb..[#temp_LOOKUP_POLICY_FORM_DATA]')		IS NOT NULL BEGIN DROP TABLE [#temp_LOOKUP_POLICY_FORM_DATA] END 
		IF OBJECT_ID('tempdb..[#tempPf1]')				IS NOT NULL BEGIN DROP TABLE [#tempPf1] END 
		IF OBJECT_ID('tempdb..[#tempControlTable]')		IS NOT NULL BEGIN DROP TABLE [#tempControlTable] END 

		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
		SET @vs_user_message = 'Error: Loading [EDW_PREPROD].[dbo].[LOOKUP_PPR_POLICY_FORM_DATA] between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*------Update etl_controller------*/
		EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error,
			@ps_comment = @vs_user_message,
			@pn_max_processed_event_id = @vn_max_event_id;

		/*------Log error in error_log table------*/
		EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
			@object_name = @vs_object_name,
			@user_message = @vs_user_message,
			@status = 0,
			@remedy = 'Contact EDW team';

		/*------Raise error to SQL Agent------*/
		SET @vs_user_message = ERROR_MESSAGE();
		SET @vn_error_severity = ERROR_SEVERITY();
		SET @vn_error_state = ERROR_STATE();

		RAISERROR (
				@vs_user_message,
				@vn_error_severity,
				@vn_error_state
				);

	END CATCH;
