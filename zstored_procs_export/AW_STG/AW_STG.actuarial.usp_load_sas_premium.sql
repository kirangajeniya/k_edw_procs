-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_sas_premium


CREATE PROCEDURE [actuarial].[usp_load_sas_premium]
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_sas_premium
	*		Desc:	Loads premium fact tables used by the actuaries inside of SAS
	*		Tables:  
	*			actuarial.SAS_Premium
	*
	*		Date:		Author:			Description:
	*		----------	------------	---------------------------------------
	*		08/02/2011	Jeff Devine		Initial version
	*		08/05/2011	Jeff Devine		Updated to new template
	*		6/5/12		rmm				performance tune
			6/5/12		rmm				fully qualified names on tables
			7/24/12		tq				remove property where clause
			1/8/13		rmm				modified idx_sas_premium 
			1/30/13		tap				performance tune
			2/1/13		rmm				modified idx to ONLINE = ON
  *   09/02/2014	Robert Mc Gonigle  Moving Actuarial SAS procs to AW_STG.
  *                                  Kanban #1217. AccuRev 905. INC0168107, CCB #4025.
  *   10/08/2014	Robert Mc Gonigle  Removed index code. This was causing locks.
  *                                  Kanban #1217. AccuRev 905. INC0168107, CCB #4025.
			29-Jul-2015			tq				removed filter on program business
  **    15/04/2019	Robert Mc Gonigle  Exclude Websure records that have the old format numbers.
  **                                   Jira WEB-176.  
			9/30/24		tap			Update to use MAP_TRANSACTION_ASLOB_EDW table
	******************************************************************************/

    SET NOCOUNT ON
  --  SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

	/*
			-- RMM tuning on 6/5/12
			-- added index on edw_preprod.dbo.MAP_POLICY_DIRECT - idx_sas_premium to remove RID lookup
			
			-- removes table scan on EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			IF EXISTS(SELECT 1 FROM EDW_PREPROD.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING') AND name = N'idx_sas_premium')
				BEGIN
					ALTER INDEX idx_sas_premium ON EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING REBUILD
					WITH (MAXDOP=8  , SORT_IN_TEMPDB = ON, ONLINE = on, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 80)
				END
			ELSE
				BEGIN
					CREATE NONCLUSTERED INDEX idx_sas_premium on EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING (CEDED_MSTR_PLCY_OID) include (
					ADJ_ACCT_PERIOD_MONTH__OI,BROKERAGE,BROKERAGEUSD,CEDEDPREMIUM,CEDEDPREMIUMUSD,DRW_SUBJECT_PREMIUM_USD,COMMISION,COMMISSIONUSD,
					DIRECT_MSTR_PLCY_OID,CLM_SECT_OID,FINANCIALS_EXCHANGE_RATE,ORIG_ORIG_CURR_OID,PREMIUM,PREMIUMUSD,TRANSACTION_ASLOB_OID)
					WITH (PAD_INDEX  = OFF, MAXDOP=8  , SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 100) ON [indexes]
				END

			-- removes missing stats on EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			IF not exists (select * from EDW_PREPROD.sys.stats where name = 'missing_stats_sas_policies' and object_id=object_id('EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING'))
			create statistics missing_stats_sas_policies on [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] (DIRECT_MSTR_PLCY_OID, ORIG_ORIG_CURR_OID, TRANSACTION_ASLOB_OID, ADJ_ACCT_PERIOD_MONTH__OI, FINANCIALS_EXCHANGE_RATE) 
			*/
        BEGIN TRANSACTION 
		
			-- Truncate table
			TRUNCATE TABLE AW_STG.actuarial.SAS_Premium
			

 
			-- Load table
			INSERT INTO AW_STG.actuarial.SAS_Premium
				(PlcyNbr,ProdDeptNm,LOB,RiskLocSt,QuoteNbr,CededPlcyNbr,ACCTPERIODYR,ACCTPERIODMTH,TXNASLOB,
				ORIGCURR,C6,ACCTPERIODQTR,EXCHRATE,PREMIUMUSD,CEDEDPREMIUMUSD,
				PREMIUMORIG,CEDEDPREMIUMORIG,BROKERAGEUSD,BROKERAGEORIG,COMMISSIONUSD,COMMISSIONORIG)
			SELECT
				mpd.PLCY_NBR AS PlcyNbr, 
				mpd.PLCY_PROD_DEPT_NAME AS ProdDeptNm,
				mpd.PLCY_LOB_NAME AS LOB,
				mpd.RISK_LOC_ST_NAME as RiskLocSt,
				CAST(null AS varchar(200)) AS QuoteNbr,
				mpc.PLCY_NBR AS CededPlcyNbr, 
				adjp.YEAR__NAME AS ACCTPERIODYR, 
				replace(adjp.MONTH_CODE, 'M', '/') AS ACCTPERIODMTH, 
				aslob.TRANSACTION_ASLOB_CODE AS TXNASLOB, 
				origcurr.ORIG_CURR_CD AS ORIGCURR, 
				adjp.QUARTER_OF_YEAR_NAME AS C6, 
				adjp.YEAR__NAME+(coalesce(' - '+adjp.QUARTER_OF_YEAR_NAME, ' - ')) AS ACCTPERIODQTR, 
				rs.FINANCIALS_EXCHANGE_RATE AS EXCHRATE, 
				sum(rs.PREMIUMUSD) AS PREMIUMUSD, 
				sum(rs.CEDEDPREMIUMUSD) AS CEDEDPREMIUMUSD, 
				sum(rs.PREMIUM) AS PREMIUMORIG, 
				sum(rs.CEDEDPREMIUM) AS CEDEDPREMIUMORIG, 
				sum(rs.BROKERAGEUSD) AS BROKERAGEUSD, 
				sum(rs.BROKERAGE) AS BROKERAGEORIG, 
				sum(rs.COMMISSIONUSD) AS COMMISSIONUSD, 
				sum(rs.COMMISION) AS COMMISSIONORIG
				
								
			FROM
			
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
				JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY origcurr ON origcurr.BE_ID = rs.ORIG_ORIG_CURR_OID 
				JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW aslob ON aslob.BE_ID = rs.TRANSACTION_ASLOB_OID
				JOIN EDW_PREPROD.dbo.MAP_TIME adjp ON rs.ADJ_ACCT_PERIOD_MONTH__OI = adjp.BE_ID
				JOIN EDW_PREPROD.dbo.MAP_POLICY_RI mpc ON mpc.BE_ID = rs.CEDED_MSTR_PLCY_OID 

			WHERE 
				
				adjp.MONTH_ NOT IN  ('$NOOID') 
				AND adjp.DAY_ = '$NOOID' 
				AND aslob.END_DATE = '12/31/9999' 
				AND origcurr.END_DATE = '12/31/9999'
				--AND mpd.PLCY_PROD_DEPT_NAME IN ('property')

			GROUP BY 
			adjp.YEAR__NAME,
				mpd.PLCY_NBR, 
				mpd.PLCY_PROD_DEPT_NAME,
				mpd.PLCY_LOB_NAME,
				mpd.RISK_LOC_ST_NAME, 
				mpc.PLCY_NBR, 
				replace(adjp.MONTH_CODE, 'M', '/'),
				aslob.TRANSACTION_ASLOB_CODE, 
				origcurr.ORIG_CURR_CD, 
				adjp.QUARTER_OF_YEAR_NAME, 
				adjp.YEAR__NAME+(COALESCE(' - '+adjp.QUARTER_OF_YEAR_NAME, ' - ')), 
				rs.FINANCIALS_EXCHANGE_RATE
 
 
 		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()

        --DELETE websure records with the old style policy numbers
        DELETE ear
        FROM aw_stg.actuarial.SAS_Premium ear
        JOIN EDW_PREPROD.cognos.att_plcy pol
        ON ear.PlcyNbr = pol.plcy_cd
        WHERE pol.source_key = 11  -- websure
        AND pol.end_date = '9999-12-31 00:00:00.000'
        AND ear.PlcyNbr NOT LIKE '%/%'


						-- Update SAS premium quote numbers
			   UPDATE   AW_STG.actuarial.SAS_Premium
			   SET      QuoteNbr = pol.QuoteNbr
			   FROM     AW_STG.actuarial.SAS_Premium pr
						INNER JOIN AW_STG.actuarial.SAS_Policy pol ON pol.PlcyNbr = pr.PlcyNbr
								
						-- Update SAS premium quote numbers
			   UPDATE   AW_STG.actuarial.SAS_Premium
			   SET      RiskLocSt = 'Uncoded'
			   WHERE    RiskLocSt = 'Not classified at this level'
					
 					
		/*Gather info for etl_controller*/

        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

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

        SET @v_user_message = 'Error: Loading fact table dbo.SAS_Premium for SAS Reporting'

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
            @status = 0, @remedy = 'Contact Tom Quinn and Guido Govers'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

