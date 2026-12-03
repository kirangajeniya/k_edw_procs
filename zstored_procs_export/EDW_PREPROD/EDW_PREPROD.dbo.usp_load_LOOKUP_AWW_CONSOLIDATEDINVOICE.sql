-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AWW_CONSOLIDATEDINVOICE



CREATE PROCEDURE [dbo].[usp_load_LOOKUP_AWW_CONSOLIDATEDINVOICE]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_AWW_CONSOLIDATEDINVOICE
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_AWW_CONSOLIDATEDINVOICE
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		08/18/2015	TQ				Initial version.
	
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

        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_AWW_CONSOLIDATEDINVOICE' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_AWW_CONSOLIDATEDINVOICE

        SELECT DISTINCT
                LTRIM(RTRIM(maporf)) COLLATE Latin1_General_CI_AI PolicyNumber ,
                ISNULL(ctry.AAAADS, 'UNCODED') CountryName ,
                b.splitdata2 AllocationPercent ,
                b.splitdata3 PremiumAllocation ,
                ISNULL(b.splitdata4, '') DeductionCode ,
                ISNULL(dedcode.IAAMCD, '') AS RevenueCode ,
                ISNULL(ABS(transdata.TransactionAmountOrig), 0) InsurancePremiumTaxOriginal ,
                ISNULL(ABS(transdata.TransactionAmountUSD), 0) InsurancePremiumTaxUSD ,
                oc.OriginalCurrencyCode ,
                CASE WHEN transdata.TransactionAmountOrig IS NOT NULL
                     THEN ABS(transdata.TransactionAmountOrig) / b.splitdata3
                     ELSE 0
                END InsurancePremiumTaxPercent
        INTO    EDW_PREPROD.dbo.LOOKUP_AWW_CONSOLIDATEDINVOICE
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUDGDF00_DeductionGroup zudg ON zudg.DGMANU = zuma.MAMANU
                                                              AND zudg.DGMASE = zuma.mamase
                INNER JOIN src_genius_db.dbo.ZHNGDF00_NarrativeGroup zhng ON DGDGNG = NGNRGU
                INNER JOIN src_genius_db.dbo.ZNNRDF00_NarrativeLine znnr ON NGNRGU = NRNRGU
		-- FUNCTION
                CROSS APPLY EDW_Staging.dbo.fnSplitString4(maporf, nrnrnr, '|')
                AS b
		-- END FUNCTION
                LEFT OUTER JOIN src_genius_db.dbo.ICDCREP_INCASDeductionCode dedcode ON dedcode.iaddcd = b.splitdata4
                LEFT OUTER JOIN ( SELECT    e5manu ,
                                            e5mase ,
                                            e3amcd RevenueCode ,
                                            E3E3A1 AS TransactionAmountOrig ,
                                            E3E3A2 TransactionAmountUSD
                                  FROM      SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5
                                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount zse3 ON E5E0CD = E3E0CD
                                                              AND E3E6CD = E5E6CD
                                ) transdata ON transdata.e5manu = MAMANU
                                               AND transdata.e5mase = MAMASE
                                               AND transdata.RevenueCode = dedcode.IAAMCD
                LEFT OUTER JOIN ( SELECT DISTINCT
                                            comanu MasterNumber ,
                                            comase MasterSequence ,
                                            COOGCU OriginalCurrencyCode
                                  FROM      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                  WHERE     COCTCO = 'prem'
                                ) oc ON oc.MasterNumber = MAMANU
                                        AND oc.MasterSequence = mamase
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area ctry ON ctry.AAAACD = b.splitdata1
        WHERE   1 = 1
                AND NRNRNR LIKE '%|%' 
		
                    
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


