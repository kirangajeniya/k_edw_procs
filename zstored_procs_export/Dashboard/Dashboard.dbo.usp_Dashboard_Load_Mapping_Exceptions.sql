-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Mapping_Exceptions



CREATE PROCEDURE [usp_Dashboard_Load_Mapping_Exceptions] (@Verbose CHAR = NULL)
AS 

	/*****************************************************************************************
	**     Name:    usp_Dashboard_Load_Mapping_Exceptions
	**     Desc:    Identifies any new mapping issues
	**     Tables:  
	**
	** 		audit.MappingIssues
	** 			Log of all data mapping issues
	**
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     09/24/2009    Jeff Devine          Initial Version
	**     11/09/2010    Brent Dej            Implement configurable starting cutoff
	**     02/08/2011    Brent Dej            Implement OpenBox source data
	**     02/07/2012    Brent Dej            Exclude $0 transactions as per main policy load
	**     07/01/2013    Tom Quinn	          Fix collation issues on OB Final
        **     12/14/2015    Brent Dej            Update SUN exceptions as part of Sun6 upgrade
        **     05/20/2016    Brent Dej            SUN6 Phase 2
	*****************************************************************************************/


    SET NOCOUNT ON

	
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

    BEGIN TRY 

        BEGIN TRANSACTION 
		

      /*
       * 
       * Step 0 - Determine build starting point
       *
       */
      DECLARE @StartYear int
      SELECT @StartYear = CONVERT(int,ParameterValue)
         FROM Dashboard.admin.BuildParameters
         WHERE ParameterName = 'BuildStart'


	/*
	* Step 1 - Truncate Audit Table
        */

	
	TRUNCATE TABLE audit.MappingIssues
	
	/*
	* Step 2 - Load all Exceptions for the EDW Earnings Tables
	*/ 
	
	-- Line Of Business
	INSERT INTO [Dashboard].[audit].[MappingIssues] ([Policy Number],[MappedCode],[MappedCode2],[EarnedCode],[EarnedCode2],[Issue],[System])
	SELECT 
			distinct [Policy Number],
			lob.LineOfBusiness,
			lob.SubLineOfBusiness,
			earn.[Product Department Name],
			earn.[lob_name],           -- fixed (BJD) was [Section Name],
			'New LOB mapping' as Issue,
			'EDW' as System
		FROM EARNINGS.dbo.TBL_EP_GP earn
			LEFT JOIN Dashboard.map.EdwLineOfBusiness lob
				on earn.[Product Department Name] = lob.EDWLineOfBusiness COLLATE DATABASE_DEFAULT
				AND earn.[lob_name] = lob.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT
		WHERE
			lob.SubLineOfBusiness IS NULL
			AND CONVERT(INT,(LEFT(earn.AccountingPeriod,4))) >= @StartYear
                        AND [Premium (USD)] <> 0 -- Feb 07, 2012: Ignore transactions where we have no premium
			

	-- Branch
	INSERT INTO [Dashboard].[audit].[MappingIssues] ([Policy Number],[MappedCode],[MappedCode2],[EarnedCode],[EarnedCode2],[Issue],[System])
	SELECT 
		distinct [Policy Number],
		bran.EdwBranch,
		'n/a' as field,
		earn.Branch,
		'n/a' as field2,
		'New Branch mapping' as Issue,
		'EDW' as System
	FROM EARNINGS.dbo.TBL_EP_GP earn
		LEFT JOIN Dashboard.map.EdwBranch bran
			ON earn.Branch = bran.EdwBranch
	WHERE
		bran.EdwBranch IS NULL
		AND CONVERT(INT,(LEFT(earn.AccountingPeriod,4))) >= @StartYear
                AND [Premium (USD)] <> 0 -- Feb 07, 2012: Ignore transactions where we have no premium


	-- Segment
	INSERT INTO [Dashboard].[audit].[MappingIssues] ([Policy Number],[MappedCode],[MappedCode2],[EarnedCode],[EarnedCode2],[Issue],[System])
	SELECT 
		distinct [Policy Number],
		segm.EdwBranch,
		'n/a' as field,
		earn.Branch,
		'n/a' as field2,
		'New Segment mapping' as Issue,
		'EDW' as System
	FROM EARNINGS.dbo.TBL_EP_GP earn
		LEFT JOIN Dashboard.map.EdwSegment segm
			on earn.Branch = segm.EdwBranch
	WHERE
		segm.EdwBranch IS NULL
		AND CONVERT(INT,(LEFT(earn.AccountingPeriod,4))) >= @StartYear
                AND [Premium (USD)] <> 0 -- Feb 07, 2012: Ignore transactions where we have no premium

	
	/*
	* Step 3 - Load all Exceptions for  TIRS
	*/ 
	
		-- Line Of Business (includes fields needed to add to the mapping tables)
	INSERT INTO [Dashboard].[audit].[MappingIssues] ([Policy Number],[MappedCode],[MappedCode2],[EarnedCode],[EarnedCode2],[Issue],[System])
        --
	SELECT DISTINCT tirs.contract_nbr,
			branch.Branch,
			tirs.trty_or_fac_text,
			tirs.division_nm,
			tirs.dept_nm,
			'New LOB mapping' as Issue,
			'TIRS' as System
	FROM EDW_Staging.dbo.dash_Final tirs
	     LEFT JOIN Dashboard.map.SunBranch branch 
                  ON tirs.L06 = branch.GLBranch COLLATE DATABASE_DEFAULT
             LEFT JOIN Dashboard.map.TirsLineOfBusiness sublob
                  ON sublob.Office = branch.Branch COLLATE DATABASE_DEFAULT
                  AND sublob.FactVsTreaty = tirs.trty_or_fac_text COLLATE DATABASE_DEFAULT
                  AND sublob.ProductGroup = tirs.division_nm COLLATE DATABASE_DEFAULT
                  AND sublob.ProductDepartment = tirs.dept_nm COLLATE DATABASE_DEFAULT
	WHERE sublob.ProductDepartment IS NULL 
          AND tirs.writtenpremium <> 0  -- Feb 07, 2012: Ignore transactions where we have no premium
			

			
	
	
	/*
	* Step 4 - Load all Exceptions for OpenBox
	*/ 
	
	-- Line Of Business (includes fields needed to add to the mapping tables)
	INSERT INTO [Dashboard].[audit].[MappingIssues] ([Policy Number],[MappedCode],[MappedCode2],[EarnedCode],[EarnedCode2],[Issue],[System])
        --
	SELECT DISTINCT ob.contract_nbr,
			branch.Branch,
			ob.trty_or_fac_text,
			ob.division_nm,
			ob.dept_nm,
			'New LOB mapping' as Issue,
			'OpenBox' as System
	FROM EDW_Staging.dbo.dash_Final_OB ob
             LEFT JOIN Dashboard.map.SunBranch branch
                  ON ob.L06 = branch.GLBranch COLLATE DATABASE_DEFAULT
             LEFT JOIN Dashboard.map.OpenBoxLineOfBusiness sublob
                  ON sublob.Office = branch.Branch  COLLATE DATABASE_DEFAULT
                  AND sublob.FactVsTreaty = ob.trty_or_fac_text  COLLATE DATABASE_DEFAULT
                  AND sublob.ProductGroup = ob.division_nm  COLLATE DATABASE_DEFAULT
                  AND sublob.ProductDepartment = ob.dept_nm  COLLATE DATABASE_DEFAULT
        WHERE sublob.ProductDepartment IS NULL	
           AND ob.writtenpremium <> 0  -- Feb 07, 2012: Ignore transactions where we have no premium
			


	/*
	* Step 5 - Load all Exceptions the SunGL Tables
	*/ 
			
	-- Line Of Business
    INSERT INTO [Dashboard].[audit].[MappingIssues] ([Policy Number],[MappedCode],[MappedCode2],[EarnedCode],[EarnedCode2],[Issue],[System])		
	SELECT null as [Policy Number],
      lob.SunLineOfBusiness,
		'n/a' as field,
		ANAL_T2,
		'n/a' as field2,
		'New LOB mapping' as Issue,
		'SunGL' as System	
FROM AW_SRC.sun.FRG_A_SALFLDG src
        inner join AW_SRC.sun.FRG_ACNT acc
		    on src.ACCNT_CODE = acc.ACNT_CODE
		inner join admin.DataImportAccountCodes code
			on LEFT(src.ACCNT_CODE,5) = code.AccountCode
		left join map.SunLineOfBusiness lob
			on src.ANAL_T2 = lob.SunLineOfBusiness 

	WHERE lob.SunLineOfBusiness is null AND src.ANAL_T2 <> '' AND src.ANAL_T2 > 'A9999' AND CONVERT(INT,(LEFT(src.PERIOD,4))) >= @StartYear

	UNION
		SELECT null as [Policy Number],
      lob.SunLineOfBusiness,
		'n/a' as field,
		ANAL_T2,
		'n/a' as field2,
		'New LOB mapping' as Issue,
		'SunGL' as System	
FROM AW_SRC.sun.FRG_B_SALFLDG src
        inner join AW_SRC.sun.FRG_ACNT acc
		    on src.ACCNT_CODE = acc.ACNT_CODE
		inner join admin.DataImportAccountCodes code
			on LEFT(src.ACCNT_CODE,5) = code.AccountCode
		left join map.SunLineOfBusiness lob
			on src.ANAL_T2 = lob.SunLineOfBusiness 

	WHERE lob.SunLineOfBusiness is null AND src.ANAL_T2 <> '' AND src.ANAL_T2 > 'A9999'  AND CONVERT(INT,(LEFT(src.PERIOD,4))) >= @StartYear
	


						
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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

