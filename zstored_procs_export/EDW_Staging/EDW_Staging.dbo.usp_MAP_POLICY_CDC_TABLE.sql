-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_MAP_POLICY_CDC_TABLE


CREATE PROCEDURE [dbo].[usp_MAP_POLICY_CDC_TABLE]
AS /*****************************************************************************
            **   Name:  [dbo].[usp_MAP_POLICY_CDC_TABLE]
            **   Desc:     updates table
            **   Tables:   edw_staging.dbo.MAP_POLICY_CDC*
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE
        BEGIN


            BEGIN TRY 

                BEGIN TRANSACTION 
                                





                TRUNCATE TABLE EDW_Staging.dbo.MAP_POLICY_CDC
                TRUNCATE  TABLE EDW_Staging.dbo.MAP_POLICY_CDC_BASE_EDW
                TRUNCATE TABLE EDW_Staging.dbo.MAP_POLICY_CDC_BASE_GNS
                TRUNCATE TABLE EDW_Staging.dbo.MAP_POLICY_CDC_BASE_MISSING


                INSERT  INTO [EDW_Staging].[dbo].[MAP_POLICY_CDC_BASE_EDW]
                        ( [plcy_cd]
                        )
                        SELECT DISTINCT
                                PLCY_CD
                        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW
                        WHERE   SUBSTRING(PLCY_CD, 1, 1) <> 'D'
		
                INSERT  INTO [EDW_Staging].[dbo].[MAP_POLICY_CDC_BASE_GNS]
                        ( [plcy_cd]
                        )
                        SELECT DISTINCT
                                MAMANU + MAMASE --as plcy_cd
                        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master

                INSERT  INTO [EDW_Staging].[dbo].[MAP_POLICY_CDC_BASE_MISSING]
                        ( [memanu] ,
                          [memase] ,
                          [meedno] ,
                          [MeMATI] ,
                          [meporf]
                        )
                        SELECT  MAMANU --as memanu
                                ,
                                MAMASE --as memase
                                ,
                                MAMAEO --as meedno
                                ,
                                CASE WHEN RTRIM(MAMATI) = '' THEN 'Uncoded'
                                     ELSE MAMATI
                                END --AS MeMATI
                                ,
                                MAPORF --as meporf 
                        FROM    EDW_Staging.dbo.MAP_POLICY_CDC_BASE_GNS g
                                LEFT OUTER JOIN EDW_Staging.dbo.MAP_POLICY_CDC_BASE_EDW e ON e.plcy_cd = g.plcy_cd COLLATE DATABASE_DEFAULT
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON g.plcy_cd = zuma.MAMANU
                                                              + zuma.MAMASE
                        WHERE   e.plcy_cd IS NULL
                                AND e.plcy_cd COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT  CDC.MAMANU + CDC.MAMASE
                                FROM    SRC_GENIUS_DB.dbo.GENZUMACHG CDC
                                WHERE   CDC.COLLECTIONDATE >= ( SELECT
                                                              CONVERT(DATETIME, etlData)
                                                              FROM
                                                              EDW_Staging.dbo._ETLControl
                                                              WHERE
                                                              etlKey = 'CDC_Date'
                                                              ) );

-- detect missing
                WITH    missing2
                          AS ( SELECT DISTINCT
                                        MAMANU + MAMASE COLLATE DATABASE_DEFAULT PLCY_CD
                               FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master
                               EXCEPT
                               SELECT DISTINCT
                                        PLCY_CD
                               FROM     EDW_PREPROD..ATT_PLCY_EDW
                               WHERE    POLICY_SOURCE = 'GENIUS'
                             )
                    INSERT  INTO [EDW_Staging].[dbo].[MAP_POLICY_CDC_BASE_MISSING]
                            ( [memanu] ,
                              [memase] ,
                              [meedno] ,
                              [MeMATI] ,
                              [meporf]
                            )
                            SELECT  MAMANU ,
                                    MAMASE ,
                                    MAMAEO ,
                                    CASE WHEN RTRIM(MAMATI) = ''
                                         THEN 'Uncoded'
                                         ELSE MAMATI
                                    END ,
                                    MAPORF
                            FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                                    INNER JOIN missing2 ON MAMANU + MAMASE = PLCY_CD
                                                           AND MAMANU + MAMASE NOT IN (
                                                           SELECT
                                                              memanu + memase
                                                           FROM
                                                              [EDW_Staging].[dbo].[MAP_POLICY_CDC_BASE_MISSING] );


                INSERT  INTO [EDW_Staging].[dbo].[MAP_POLICY_CDC]
                        ( [MEMANU] ,
                          [MEMASE] ,
                          [MEEDNO] ,
                          [MEMATI] ,
                          [MEPORF]
                        )
                        SELECT DISTINCT
                                MEMANU ,
                                MEMASE ,
                                MEEDNO ,
                                CASE WHEN RTRIM(MEMATI) = '' THEN 'Uncoded'
                                     ELSE MEMATI
                                END --AS MEMATI
                                ,
                                MEPORF
                        FROM    SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
                                INNER JOIN SRC_GENIUS_DB.dbo.GENZUMACHG CDC ON CDC.MAMANU = ZUME.MEMANU
                                                              AND CDC.MAMASE = ZUME.MEMASE
                        WHERE   CDC.COLLECTIONDATE >= ( SELECT
                                                              CONVERT(DATETIME, etlData)
                                                        FROM  EDW_Staging.dbo._ETLControl
                                                        WHERE etlKey = 'CDC_Date'
                                                      )
                                      
                                      

                INSERT  INTO [EDW_Staging].[dbo].[MAP_POLICY_CDC]
                        ( [MEMANU] ,
                          [MEMASE] ,
                          [MEEDNO] ,
                          [MEMATI] ,
                          [MEPORF]
                        )
                        SELECT DISTINCT
                                MEMANU ,
                                MEMASE ,
                                MEEDNO ,
                                CASE WHEN RTRIM(MEMATI) = '' THEN 'Uncoded'
                                     ELSE MEMATI
                                END --AS MEMATI
                                ,
                                MEPORF
                        FROM    SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
                                INNER JOIN ( SELECT LEFT(LTRIM(RTRIM(E9EDFK)),
                                                         6) AS MAMANU ,
                                                    RIGHT(LTRIM(RTRIM(E9EDFK)),
                                                          3) AS MAMASE ,
                                                    EDW_Staging.dbo.udfOconv(E9EDDT) AS COLLECTIONDATE
                                             FROM   SRC_GENIUS_DB.dbo.ZWE9DF00
                                             WHERE  E9EDFN = 'POLICY'
                                           ) CDC ON CDC.MAMANU = ZUME.MEMANU
                                                    AND CDC.MAMASE = ZUME.MEMASE
                        WHERE   CDC.COLLECTIONDATE >= ( SELECT
                                                              CONVERT(DATETIME, etlData)
                                                        FROM  EDW_Staging.dbo._ETLControl
                                                        WHERE etlKey = 'CDC_Date'
                                                      )
                                AND CDC.MAMANU + CDC.MAMASE NOT IN (
                                SELECT  MEMANU + MEMASE
                                FROM    [EDW_Staging].[dbo].[MAP_POLICY_CDC] )
                                     

                INSERT  INTO [EDW_Staging].[dbo].[MAP_POLICY_CDC]
                        ( [MEMANU] ,
                          [MEMASE] ,
                          [MEEDNO] ,
                          [MEMATI] ,
                          [MEPORF]
                        )
                        SELECT DISTINCT
                                [memanu] ,
                                [memase] ,
                                [meedno] ,
                                [MeMATI] ,
                                [meporf]
                        FROM    EDW_Staging.dbo.MAP_POLICY_CDC_BASE_MISSING where [memanu] + [memase] not in (select memanu+memase from [EDW_Staging].[dbo].[MAP_POLICY_CDC])
                                                                                                
                                /*Gather info for etl_controller*/
                                                
                SET @vn_rows_processed = ROWCOUNT_BIG()
                SET @vn_last_processed_event_id = SCOPE_IDENTITY()
                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                  @vn_max_event_id)
			                                         
                SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                               FROM     ETL.dbo.day
                                               WHERE    today = 1
                                             )    

											/*Update etl_controller:*/
			                       
                EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                                /*Update etl_controller:*/

                EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
                                /*Log error in error_log table */

                EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH     

        END