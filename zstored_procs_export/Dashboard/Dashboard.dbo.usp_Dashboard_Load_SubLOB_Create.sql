-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_SubLOB_Create



CREATE PROCEDURE [dbo].[usp_Dashboard_Load_SubLOB_Create] (@Verbose CHAR = NULL)
AS  


	/*****************************************************************************
	**     Name:    usp_Dashboard_Load_SubLOB_Create
	**     Desc:    Automatically populate mapping entries for missing sub-LOB's 
	**                This is based on guidelines from Finance whereby most new sub-LOBs 
	**                maintain same naming convention in the Dashboard as in the source system
	**                and can be added automatically for LOBs with a simple 1-1 mapping between 
	**                source and Dashboard. Property is a notable exception where the mapping is
	**                not straight forward and must be handled manually.
	**     Tables:  map.EdwLineOfBusiness
	**              map.TirsLineOfBusiness
	**
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     11/19/2010    Brent Dej            Initial Version
	**     12/05/2010    Brent Dej            Add property/casualty indicator for EDW 
	**                                         (can't do automatically for TIRS, default to casualty)
	**     02/22/2012    Brent Dej            Exclude LOBs that map to BOTH property & casualty, as we can't determine the flag value
        **     11/18/2013    Brent Dej           TIRS property/casulaty indicator becomes Not Coded (varchar)
	**	   2015-03-18	 Gray Eastaugh		  Addition of transaction lob union query
        **     06/26/2015    Brent Dej            Optimize the transaction lob query
        **     11/15/2015    Brent Dej            Allow for >50 char lob_name
        **     06/30/2017    Brent Dej            Changes for Premium System data
        **     11/21/2018    Brent Dej            Replace reference to legacy LOB map table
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

    BEGIN TRY 

        BEGIN TRANSACTION 





DECLARE @rc INT

     /*
      * 
      * Step 1 - EDW Line of Business Mappings
      *
      */
   
   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT 'Adding EdwLineOfBusiness mappings'
      END
	

   DECLARE @StartYear int
   SELECT @StartYear = CONVERT(int,ParameterValue)
      FROM dashboard.admin.BuildParameters
      WHERE ParameterName = 'BuildStart'


   SELECT DISTINCT PLCY_PROD_DEPT_NAME as EDWLineOfBusiness, PLCY_LOB_NAME as EDWSubLineOfBusiness
      INTO #temp1
      FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT 
      WHERE MSTR_PLCY_CD_1 IN ('Not classified at this level','1')
         AND YEAR(EXP__1) >= @StartYear
         AND PLCY_LOB_NAME NOT IN ('Not classified at this level', 'Uncoded')

   SELECT DISTINCT RS.TXN_PROD_DEPT_NM as EDWLineOfBusiness, lob.TRANSACTION_LOB_NAME as EDWSubLineOfBusiness
      INTO #temp2
      FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL INNER JOIN
           EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RS 
             ON POL.BE_ID=RS.DIRECT_MSTR_PLCY_OID INNER JOIN
           EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB  -- New LOB map table (BJD Nov 21 2018)
             ON rs.TRANSACTION_LOB_OID=lob.be_id 
             AND LOB.END_DATE='9999-12-31' 
      WHERE YEAR(POL.EXP__1) >= @StartYear
         AND LOB.TRANSACTION_LOB_NAME NOT IN ('Not classified at this level', 'Uncoded') 
         AND (RS.TXN_PROD_DEPT_NM  IS NOT NULL AND RS.TXN_PROD_DEPT_NM  <>'')

   INSERT dashboard.map.EdwLineOfBusiness
   SELECT DISTINCT 
		edw.EDWLineOfBusiness, 
		lob3.LineOfBusiness, 
		edw.EDWSubLineOfBusiness AS EDWSubLineOfBusiness , 
		LEFT(edw.EDWSubLineOfBusiness,50) AS EDWSubLineOfBusiness,
		lob3.IsProperty
      FROM 
      (SELECT * FROM #temp1
	  UNION 
       SELECT * FROM #temp2
      ) edw

   -- exclude EDW lines of business that do not uniquely map to a single Dashboard line of business (ie iBind, Property)
   INNER JOIN 
      (SELECT lob1.EdwLineOfBusiness 
           FROM
           (SELECT DISTINCT EdwLineOfBusiness, LineOfBusiness, IsProperty
                   FROM dashboard.map.EdwLineOfBusiness) lob1
       GROUP BY lob1.EdwLineOfBusiness HAVING COUNT(*) = 1
      ) lob2 
     ON edw.EDWLineOfBusiness = lob2.EDWLineOfBusiness COLLATE DATABASE_DEFAULT  

   -- translate the EDW line of business   
   INNER JOIN 
      (SELECT DISTINCT EdwLineOfBusiness, LineOfBusiness, IsProperty
           FROM dashboard.map.EdwLineOfBusiness
      ) lob3
      ON edw.EdwLineOfBusiness = lob3.EdwLineOfBusiness COLLATE DATABASE_DEFAULT

   -- exclude mappings that exist already
   LEFT OUTER JOIN 
      dashboard.map.EdwLineOfBusiness mp
      ON edw.EDWLineOfBusiness = mp.EDWLineOfBusiness COLLATE DATABASE_DEFAULT
      AND edw.EDWSubLineOfBusiness = mp.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT
   WHERE mp.EdwLineOfBusinessID IS NULL 


   SELECT @rc = @@ROWCOUNT

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' -- added '+convert(varchar(5),@rc)+' EdwLineOfBusiness mappings'
      END

     /*
      * 
      * Step 2 - TIRS Line of Business Mappings
      *
      */

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT 'Adding TirsLineOfBusiness mappings'
      END

   INSERT dashboard.map.TirsLineOfBusiness
   SELECT tirs.Branch, tirs.trty_or_fac_text, tirs.division_nm, tirs.dept_nm, lob3.LineOfBusiness, tirs.dept_nm, 'Not Coded' -- can't tell property/casualty
      FROM
      (SELECT DISTINCT branch.Branch, t.trty_or_fac_text, t.division_nm, t.dept_nm 
	   FROM EDW_Staging.dbo.dash_Final t
	        LEFT JOIN Dashboard.map.SunBranch branch ON t.L06 = branch.GLBranch COLLATE DATABASE_DEFAULT
      ) tirs

   -- exclude TIRS lines of business that do not uniquely map to a single Dashboard line of business (ie iBind, Property)
   INNER JOIN 
      (SELECT Office, FactVsTreaty, ProductGroup
           FROM 
           (SELECT DISTINCT Office, FactVsTreaty, ProductGroup, LineOfBusiness
             FROM dashboard.map.TirsLineOfBusiness) lob1
       GROUP BY Office, FactVsTreaty, ProductGroup HAVING COUNT(*) = 1
       ) lob2
       ON tirs.Branch = lob2.Office AND tirs.trty_or_fac_text = lob2.FactVsTreaty AND tirs.division_nm = lob2.ProductGroup

   -- translate the TIRS line of business  
   INNER JOIN 	
      (SELECT DISTINCT Office, FactVsTreaty, ProductGroup, LineOfBusiness
           FROM dashboard.map.TirsLineOfBusiness
      ) lob3
      ON tirs.Branch = lob3.Office AND tirs.trty_or_fac_text = lob3.FactVsTreaty AND tirs.division_nm = lob3.ProductGroup

   -- exclude mappings that exist already			
   LEFT JOIN 
      dashboard.map.TirsLineOfBusiness mp
      ON mp.Office = tirs.Branch
      AND mp.FactVsTreaty = tirs.trty_or_fac_text
      AND mp.ProductGroup = tirs.division_nm
      AND mp.ProductDepartment = tirs.dept_nm
   WHERE TirsLineOfBusinessID IS NULL

  
   SELECT @rc = @@ROWCOUNT

   IF @Verbose IS NOT NULL 
      BEGIN
         PRINT ' -- added '+convert(varchar(5),@rc)+' TirsLineOfBusiness mappings'
      END
      
      
      
						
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


