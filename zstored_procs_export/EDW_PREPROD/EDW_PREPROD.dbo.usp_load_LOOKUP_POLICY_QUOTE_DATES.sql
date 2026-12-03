-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_QUOTE_DATES


--EXEC dbo.usp_load_LOOKUP_POLICY_QUOTE_DATES

CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_QUOTE_DATES
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_QUOTE_DATES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_POLICY_QUOTE_DATES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
  **    28/11/2016  Robert Mc Gonigle  Initial version.
  **                                   AccuRev 3066. INC0285841, CCB #7845.
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

		    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_QUOTE_DATES

		    INSERT INTO EDW_PREPROD.dbo.LOOKUP_POLICY_QUOTE_DATES
			    (PolicyNumber
			    , QuoteLoggedDate
			    , ProcessingStartDate
			    , ClosedDate
			    , SystemBoundDate)

        --OPENBOX DATES
        SELECT PolicyNumber
        ,MAX(QuoteLoggedDate) AS QuoteLoggedDate
        ,MAX(ProcessingStartDate) AS ProcessingStartDate
        ,MAX(ClosedDate) AS ClosedDate
        ,MAX(SystemBoundDate) AS SystemBoundDate
       FROM
       (          
        SELECT REPLACE(p.sPolicyReference, ' ', '') AS PolicyNumber ,
          CAST('1900-01-01' AS DATE) AS QuoteLoggedDate ,
	        CAST('1900-01-01' AS DATE) AS ProcessingStartDate ,
          CAST('1900-01-01' AS DATE) AS ClosedDate ,
          MAX(CAST(ISNULL(ast.dtTransition, '1900-01-01') AS DATE)) AS SystemBoundDate
        FROM SRC_LLOYDS_DB.dbo.Policy p
        INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps
        ON ps.lPolicyKey = p.lPolicyKey
        JOIN SRC_LLOYDS_DB.dbo.AuditStateTransitions ast 
        ON ps.lPolicySectionKey = ast.lInstanceKey
        AND ast.lEntityKey = 614
        INNER JOIN SRC_LLOYDS_DB.dbo.ENTITYSTATEMEMBERS esm
        ON esm.lEntityStateMemberKey = ast.lEntityStateMemberKey
        INNER JOIN SRC_LLOYDS_DB.dbo.vSecurityUsers su
        ON su.lSecurityUserKey = ast.lSecurityUserKey
        WHERE 1 = 1
        AND sEntityStateMember = 'Written'
        GROUP BY REPLACE(p.sPolicyReference, ' ', '')

        UNION

        SELECT REPLACE(p.sPolicyReference, ' ', '') AS PolicyNumber ,
          CAST('1900-01-01' AS DATE) AS QuoteLoggedDate ,
	        MIN(CAST(ISNULL(ps.dtFirmOrderNoted, '1900-01-01') AS DATE)) AS ProcessingStartDate ,
          MAX(CAST(ISNULL(ast.dtTransition, '1900-01-01') AS DATE)) AS ClosedDate ,
          CAST('1900-01-01' AS DATE) AS SystemBoundDate  -- get source for this
        FROM SRC_LLOYDS_DB.dbo.Policy p
        INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps
        ON ps.lPolicyKey = p.lPolicyKey
        inner join SRC_LLOYDS_DB.dbo.AuditStateTransitions ast
        on ast.lEntityKey = 614  -- Policy Section entity
        and ast.lInstanceKey = ps.lPolicySectionKey
        GROUP BY REPLACE(p.sPolicyReference, ' ', '')--, ast.dtTransition
        ) l
        GROUP BY PolicyNumber       
        
        UNION
        
        --GENIUS DATES
        SELECT REPLACE(zuma.MAPORF, ' ', '') AS PolicyNumber ,
          MIN(CAST(EDW_Staging.dbo.udfOconv(CASE MAMAI1 WHEN 2 THEN zuma.MAMAWD ELSE 0 END) AS DATE)) AS QuoteLoggedDate ,
          MIN(CAST(EDW_Staging.dbo.udfOconv(CASE MAMAI1 WHEN 1 THEN zuma.MAMAWD ELSE 0 END) AS DATE)) AS ProcessingStartDate ,
          MAX(CAST(EDW_Staging.dbo.udfOconv(CASE WHEN MAMAI1 = 2 AND MAMAI2 = 5 THEN zuma.MADTLU ELSE 0 END) AS DATE)) AS ClosedDate ,
          MAX(CAST(EDW_Staging.dbo.udfOconv(zuel.ELDTSE) AS DATE)) AS SystemBoundDate
        FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master AS zuma
        LEFT JOIN src_genius_db.dbo.ZUELDF00_EndorsementLog zuel
        ON zuma.MAMANU = zuel.ELMANU
        AND zuma.MAMASE = zuel.ELMASE
        GROUP BY REPLACE(zuma.MAPORF, ' ', '')
        --ORDER BY REPLACE(zuma.MAPORF, ' ', '')
        

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

