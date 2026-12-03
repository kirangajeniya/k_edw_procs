-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_BrokerContact


CREATE PROCEDURE Dragon.usp_load_BrokerContact
AS 
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
		
		-- Legacy table to be reviewed and removed 

            TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_BROKERCONTACT

            INSERT INTO EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
                    ( BrokerContactCode ,
                      BrokerContactName ,
                      BrokerCompanyCode ,
                      BrokerCompanyName ,
                      BrokerContactFirstName ,
                      BrokerContactLastName ,
                      BrokerContactTitle ,
                      BrokerContactPhone ,
                      BrokerContactEmail	
                    )
                    SELECT  BrokerContactCode = 'DRC' + prodcontactid ,
                            BrokerContactName = prodconfirstname + ' ' + prodconlastname ,
                            BrokerCompanyCode = 'DRP' + prodconprodid ,
                            BrokerCompanyName = p.CompanyName ,
                            BrokerContactFirstName = prodconfirstname ,
                            BrokerContactLastName = prodconlastname ,
                            BrokerContactTitle = ISNULL(prodcontitle, '') ,
                            BrokerContactPhone = ISNULL(prodconphone, '') ,
                            BrokerContactEmail = ISNULL(prodconemail, '')
                    FROM    SRC_DRW_DB.dbo.V_EDW_PRODUCERCONTACT_FULL_WITH_CDC pc
                            INNER JOIN EDW_Staging.dbo.MAP_DRW_BROKER p ON 'DRP' + pc.prodconprodid = p.companycode

            UPDATE  EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
            SET     BrokerContactName = BrokerContactFirstName ,
                    BrokerContactlastName = CASE WHEN LEN(BrokerContactFirstName) > PATINDEX('% %', BrokerContactFirstName)
                                                 THEN RIGHT(BrokerContactFirstName, LEN(BrokerContactFirstName) - PATINDEX('% %',BrokerContactFirstName))
                                                 ELSE BrokerContactFirstName
                                            END ,
                    BrokerContactFirstName = LEFT(BrokerContactFirstName, PATINDEX('% %', BrokerContactFirstName))
            FROM    EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
            WHERE   BrokerContactName IS NULL
                    AND BrokerContactLastName IS NULL
                    AND BrokerContactFirstName IS NOT NULL

            UPDATE  EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
            SET     BrokerContactName = 'Uncoded' ,
                    BrokerContactLastName = 'Uncoded' ,
                    BrokerContactFirstName = 'Uncoded'
            WHERE   BrokerContactName IS NULL
                    AND BrokerContactLastName IS NULL
                    AND BrokerContactFirstName IS NULL

            UPDATE  EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
            SET     BrokerContactTitle = 'Uncoded'
            WHERE   BrokerContactTitle IS NULL
                    OR LTRIM(RTRIM(BrokerContactTitle)) = ''

            UPDATE  EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
            SET     BrokerContactPhone = 'Uncoded'
            WHERE   BrokerContactPhone IS NULL
                    OR LTRIM(RTRIM(BrokerContactPhone)) = ''

            UPDATE  EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
            SET     BrokerContactEmail = 'Uncoded'
            WHERE   BrokerContactEmail IS NULL
                    OR LTRIM(RTRIM(BrokerContactEmail)) = ''

		-- End Legacy table

            TRUNCATE TABLE EDW_Staging.Dragon.BrokerContact

            INSERT  INTO EDW_Staging.Dragon.BrokerContact
                    ( BrokerContactCode ,
                      BrokerContactName ,
                      BrokerCompanyCode ,
                      BrokerCompanyName ,
                      BrokerContactFirstName ,
                      BrokerContactLastName ,
                      BrokerContactTitle ,
                      BrokerContactPhone ,
                      BrokerContactEmail
                    )
            SELECT    BrokerContactCode ,
                      BrokerContactName ,
                      BrokerCompanyCode ,
                      BrokerCompanyName ,
                      BrokerContactFirstName ,
                      BrokerContactLastName ,
                      BrokerContactTitle ,
                      BrokerContactPhone ,
                      BrokerContactEmail
           FROM      EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
           WHERE     BrokerContactCode in (select 'DRC' + PRODCONTACTID from  SRC_DRW_DB.dbo.V_EDW_PRODUCERCONTACT_delta)

						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

