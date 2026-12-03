-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROPERTY_ATTACHMENTS


CREATE PROCEDURE dbo.usp_load_LOOKUP_PROPERTY_ATTACHMENTS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROPERTY_ATTACHMENTS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PROPERTY_ATTACHMENTS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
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

        TRUNCATE TABLE edw_preprod.dbo.LOOKUP_PROPERTY_ATTACHMENTS

			-- property attachments check tq 08-Jun-2010
        INSERT  EDW_PREPROD.dbo.LOOKUP_PROPERTY_ATTACHMENTS
                ( PolicyNumber ,
                  PolicyName ,
                  BranchName ,
                  InceptionDate ,
                  ExpiryDate ,
                  UnderwriterName ,
                  TreatyNumber ,
                  SectionSequence ,
                  SectionDetailSequence ,
                  CoverageSequence ,
                  InforceFlag
					
                )
                SELECT DISTINCT
                        zuma.maporf AS PolicyNumber ,
                        zuma.MAMATI AS PolicyName ,
                        mp.BRANCH_NAME AS BranchName ,
                        CAST(mp.INCEPT__1 AS DATETIME) AS InceptionDate ,
                        CAST(mp.EXP__1 AS DATETIME) AS ExpiryDate ,
                        mp.UW_NAME AS UnderwriterName ,
                        zumari.MAPORF AS TreatyNumber ,
                        zuri.RIRKRS AS SectionSequence ,
                        zuri.RISDSQ AS SectionDetailSequence ,
                        RICVSQ AS CoverageSequence ,
                        CASE WHEN EXP__1 >= GETDATE() THEN 'In Force'
                             ELSE 'Expired'
                        END AS InforceFlag
                FROM    SRC_GENIUS_DB.dbo.ZURIDF00_RIAttachment zuri
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zumari ON RIRIMN = zumari.MAMANU
                                                              AND RIrims = zumari.MAMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON RIMANU = zuma.MAMANU
                                                              AND RIMASE = zuma.mamase
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp ON mp.PLCY_NBR = zuma.MAPORF COLLATE database_default
                WHERE   zuma.MAMAPC LIKE 'prop%'
                        AND zumari.MAMJCD = 'tty'
                        AND CASE WHEN zuri.RISDSQ <> '' THEN '*CHECK'
                                 WHEN RICVSQ <> '' THEN '*CHECK'
                                 ELSE 'OK'
                            END = '*CHECK'

						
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

