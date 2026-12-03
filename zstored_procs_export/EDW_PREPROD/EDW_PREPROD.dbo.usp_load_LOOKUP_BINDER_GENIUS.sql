-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_BINDER_GENIUS


--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS WHERE PolicyNumber IN ('C051206/001', 'C022736/004')
--SELECT TOP 10 * FROM EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS WHERE MasterPolicy IN ('C022736/004')

CREATE PROCEDURE dbo.usp_load_LOOKUP_BINDER_GENIUS
AS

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

-- Binder Lookups
-- GENIUS
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS;
            WITH    epiCcy
                      AS ( SELECT   y.PolicyNumber ,
                                    y.EPI_CCY ,
                                    y.r
                           FROM     ( SELECT    x.PolicyNumber ,
                                                x.EPI_CCY ,
                                                RANK() OVER ( PARTITION BY x.PolicyNumber ORDER BY x.EPI_CCY ) AS r
                                      FROM      ( SELECT  DISTINCT
                                                            CONVERT(VARCHAR(50), LTRIM(RTRIM(zuma.MAPORF))) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                                                            CONVERT(VARCHAR(3), LTRIM(RTRIM(COOGCU))) COLLATE Latin1_General_CI_AI AS EPI_CCY
                                                  FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                                                  WHERE     1 = 1
                                                            AND COCTCO = 'PREM'
                                                ) x
                                    ) y
                           WHERE    r = 1
                         )
            INSERT  INTO EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS
                    SELECT     DISTINCT
                            CONVERT(VARCHAR(50), LTRIM(RTRIM(zuma.MAPORF))) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                            CONVERT(VARCHAR(50), ISNULL(poltype.CVV235, '')) COLLATE Latin1_General_CI_AI AS PolicyType ,
                            CONVERT(VARCHAR(50), ISNULL(MYEDR1, '')) COLLATE Latin1_General_CI_AI AS MasterPolicy ,
                            --CONVERT(VARCHAR(50), MYC103) COLLATE Latin1_General_CI_AI AS YOA ,
                            CONVERT(VARCHAR(50), YEAR(CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(ZUMA.MAICDT)))) AS YOA ,
                            CONVERT(VARCHAR(50), ISNULL(bordfreq.AVAVDS, '')) COLLATE Latin1_General_CI_AI AS BordereauFrequency ,
                            ISNULL(CONVERT(DECIMAL(20, 2), MYENU1), 0) AS MasterEPI , -- added by streebo on 28/11/2014						
                            COALESCE(epiCcy.EPI_CCY, epiCcyMstr.EPI_CCY) AS EPI_CCY ,
                            0.0 AS GPI
                    FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                              AND SKMASE = SFMASE
                                                              AND SKRKRS = SFRKRS
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                              AND SFMASE = zuco.COMASE
                                                              AND SFRKRS = CORKRS
                                                              AND SFSDSQ = COSDSQ
                                                              AND zuco.COCTCO = 'BNDR'
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.CORKRS = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                            INNER JOIN (SELECT MYEDSG, MYCO01, MYCO02, MYC103, MYEDR1, MYENU1
								FROM SRC_GENIUS_DB.dbo.ZUMYDF00 zumy_ 
								INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0_ ON zum0_.M0EDSG = zumy_.MYEDSG) zumy ON zum0.M0EDSG = zumy.MYEDSG
                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 poltype ON poltype.CVVG01 = 'BD'
                                                              AND poltype.CVV243 = MYCO01
                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value bordfreq ON bordfreq.AVVLCD = 'BX'
                                                              AND bordfreq.AVAVCD = MYCO02
                            LEFT JOIN epiCcy ON CONVERT(VARCHAR(50), ISNULL(MYEDR1,
                                                              '')) = epiCcy.PolicyNumber
                            LEFT JOIN epiCcy epiCcyMstr ON CONVERT(VARCHAR(50), LTRIM(RTRIM(zuma.MAPORF))) = epiCcyMstr.PolicyNumber
                    WHERE   1 = 1
                            AND MYCO01 <> '1'
                            AND zum0.M0SDSQ = '001';

                    --Populate GPI column
                    UPDATE lbg
                    SET GPI = zumy.MYENU2
                    FROM EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS lbg
                    JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                    ON lbg.PolicyNumber = zuma.MAPORF COLLATE DATABASE_DEFAULT
                    JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco
                    ON zuma.MAMANU = zuco.COMANU
                    AND zuma.MAMASE = zuco.COMASE
                    JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zumo
                    ON zuco.COMANU = zumo.M0MANU
                     AND zuco.COMASE = zumo.M0MASE
                     AND zuco.CORKRS = zumo.M0RKRS
                     AND zuco.COSDSQ = zumo.M0SDSQ
                     AND zuco.COCVSQ = zumo.M0CVSQ
                     AND zuco.COCTCO = 'BNDR'
                    JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy
                    ON zumo.M0EDSG = zumy.MYEDSG

                    --Set all the 'declaration' policies to have the YOA of their 'master' policies.
                    UPDATE g_dec
                    SET g_dec.YOA = g_mas.YOA
                    --SELECT g_mas.PolicyNumber, g_mas.PolicyType, g_mas.MasterPolicy, g_mas.YOA
                    --, g_dec.PolicyNumber, g_dec.PolicyType, g_dec.MasterPolicy, g_dec.YOA
                    FROM EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS g_mas
                    JOIN EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS g_dec
                    ON g_mas.PolicyNumber = g_dec.MasterPolicy
                    --AND g_mas.PolicyNumber = 'C022736/004'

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

