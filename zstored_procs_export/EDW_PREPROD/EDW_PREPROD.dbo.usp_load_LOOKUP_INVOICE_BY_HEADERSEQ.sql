-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_INVOICE_BY_HEADERSEQ


--EXEC dbo.usp_load_LOOKUP_INVOICE_BY_HEADERSEQ

CREATE PROCEDURE dbo.usp_load_LOOKUP_INVOICE_BY_HEADERSEQ
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_INVOICE_BY_HEADERSEQ
	**		Desc:	Loads LOOKUP_INVOICE_BY_HEADERSEQ     
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		11/09/2016	Chris O Toole Initial Creation.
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

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_INVOICE_BY_HEADERSEQ

		;
        WITH    INVOICE_CTD
                  AS ( SELECT   zse0.E0E0CD AS StatsHeaderSequence ,
                                zuma.MAPORF AS PolicyNumber ,
                                zse0.E0MANU AS MasterNumber ,
                                zse0.E0MASE AS MasterSequence ,
                                SUBSTRING(( CAST(zse0.E0FCRP + 190000 AS CHAR(6)) ),
                                          1, 4) + '/'
                                + SUBSTRING(( CAST(zse0.E0FCRP + 190000 AS CHAR(6)) ),
                                            5, 2) AS StatementPeriod ,
                                CAST(SUBSTRING(( CAST(zse0.E0DJD1 + 19000000 AS CHAR(8)) ),
                                               1, 4) + '-'
                                + SUBSTRING(( CAST(zse0.E0DJD1 + 19000000 AS CHAR(8)) ),
                                            5, 2) + '-'
                                + SUBSTRING(( CAST(zse0.E0DJD1 + 19000000 AS CHAR(8)) ),
                                            7, 2) AS DATETIME) AS StatementDate ,
                                CAST(SUBSTRING(( RIGHT('000000'
                                                       + RTRIM(ISNULL(zse0.E0DJQ1,
                                                              '0')), 6) ), 3,
                                               2) + ':'
                                + SUBSTRING(( RIGHT('000000'
                                                    + RTRIM(ISNULL(zse0.E0DJQ1,
                                                              '0')), 6) ), 5,
                                            2) AS TIME) AS StatementTime ,
                                zse0.E0OGCU AS OriginalCurrencyCode ,
                                CASE zse0.E0E0C1
                                  WHEN 0
                                  THEN ( SELECT DISTINCT
                                                MAX(zse0a.E0E0CD)
                                         FROM   [SRC_GENIUS_DB].[dbo].[ZSE0DF00_StatisticsHeader] zse0a
                                         WHERE  zse0.E0MANU = zse0a.E0MANU
                                                AND zse0.E0MASE = zse0a.E0MASE
                                                AND zse0.E0DJD1 = zse0a.E0DJD1
                                                AND zse0.E0DJQ1 = zse0a.E0DJQ1
                                       )
                                  ELSE ( SELECT DISTINCT
                                                MAX(zse0a.E0E0C1)
                                         FROM   [SRC_GENIUS_DB].[dbo].[ZSE0DF00_StatisticsHeader] zse0a
                                         WHERE  zse0.E0MANU = zse0a.E0MANU
                                                AND zse0.E0MASE = zse0a.E0MASE
                                                AND zse0.E0DJD1 = zse0a.E0DJD1
                                                AND zse0.E0DJQ1 = zse0a.E0DJQ1
                                       )
                                END AS InvoiceNumber
                       FROM     [SRC_GENIUS_DB].[dbo].[ZSE0DF00_StatisticsHeader] zse0
                                INNER JOIN [SRC_GENIUS_DB].[dbo].[ZUMADF00_Master] zuma ON zse0.E0MANU = zuma.MAMANU
                                                              AND zse0.E0MASE = zuma.MAMASE
                       GROUP BY zuma.MAPORF ,
                                zse0.E0MANU ,
                                zse0.E0MASE ,
                                zse0.E0DJD1 ,
                                zse0.E0DJQ1 ,
                                zse0.E0FCRP ,
                                zse0.E0OGCU ,
                                zse0.E0E0CD ,
                                zse0.E0E0C1 ,
                                zse0.E0E0F8
                       HAVING   ( zse0.E0MANU + zse0.E0MASE ) = ( SELECT DISTINCT
                                                              ( zddr.DRMANU
                                                              + zddr.DRMASE ) AS numberseq
                                                              FROM
                                                              [SRC_GENIUS_DB].[dbo].[ZDDRDF00_DocumentRequest] zddr
                                                              WHERE
                                                              zddr.DRMANU = zse0.E0MANU
                                                              AND zddr.DRMASE = zse0.E0MASE
                                                              AND zddr.DRDYUC = 'INM'
                                                              )
                                AND zse0.E0E0F8 = 'C'
                     )


		INSERT INTO EDW_PREPROD.dbo.LOOKUP_INVOICE_BY_HEADERSEQ
			( [StatsHeaderSequence] ,
              [PolicyNumber],
              [MasterNumber]  ,
              [MasterSequence]  ,
              [StatementPeriod]  ,
              [StatementDate] ,
              [StatementTime]  ,
              [OriginalCurrencyCode]  ,
              [InvoiceNumber] )
			  SELECT [StatsHeaderSequence] ,
                    [PolicyNumber] ,
                    [MasterNumber] ,
                    [MasterSequence] ,
                    [StatementPeriod] ,
                    [StatementDate] ,
                    [StatementTime] ,
                    [OriginalCurrencyCode] ,
                    [InvoiceNumber]
            FROM    INVOICE_CTD
            ORDER BY 1 
		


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

