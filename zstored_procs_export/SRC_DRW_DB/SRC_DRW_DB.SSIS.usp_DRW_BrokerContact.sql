-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_BrokerContact


CREATE PROCEDURE SSIS.usp_DRW_BrokerContact
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_BrokerContact


			07/24/2009 rmotiani
			12/28/12	rmm			proc template
			01/14/13	tap			optimize for performance


	**
	******************************************************************************/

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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
	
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


            IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'MAP_DRW_BROKERCONTACT_delta' ) 
            DROP TABLE EDW_Staging.dbo.MAP_DRW_BROKERCONTACT_delta
                
            SELECT DISTINCT
                    *
            INTO    EDW_Staging.dbo.MAP_DRW_BROKERCONTACT_delta
            FROM    EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
            WHERE   BrokerContactCode IN (
                    SELECT  contactcode
                    FROM    EDW_Staging.dbo.MAP_DRW_BRKRCON_KEY_DELTA )

            INSERT  INTO EDW_Staging.dbo.STG_CBE_BrokerContact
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
                    SELECT DISTINCT
                            *
                    FROM    ( SELECT    *
                              FROM      EDW_Staging.dbo.MAP_DRW_BROKERCONTACT_delta
                              WHERE     BrokerContactCode NOT IN (
                                        SELECT  BrokerContactCode
                                        FROM    EDW_Staging.dbo.STG_CBE_BrokerContact )
                              UNION ALL
                              SELECT    *
                              FROM      EDW_Staging.dbo.MAP_DRW_BROKERCONTACT
                              WHERE     BrokerContactCode COLLATE database_default NOT IN (
                                        SELECT  BKC.BRKR_CONT_CD
                                        FROM    EDW_PREPROD.dbo.ATT_BRKR_CONT BKC )
                                        AND BrokerContactCode NOT IN (
                                        SELECT  BrokerContactCode
                                        FROM    EDW_Staging.dbo.STG_CBE_BrokerContact )---added by rmotiani 08/17/2009 
                            ) t1

						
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

