-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_NZMGA


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_NZMGA
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_NZMGA
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_NZMGA.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**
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

        TRUNCATE TABLE EDW_PREPROD.[dbo].[LOOKUP_NZMGA];
        INSERT  INTO EDW_PREPROD.[dbo].[LOOKUP_NZMGA]
                ( [PolicyNumber] ,
                  [D_O] ,
                  [CorpLiab] ,
                  [EmpLiab] ,
                  [PensionTrust] ,
                  [Crime] ,
                  [StatLiab] ,
                  [EL_Excluded] ,
                  [StatLiab_Limit] ,
                  [StatLiab_Attachment] ,
                  [EL_Excluded_Limit] ,
                  [EL_Excluded_Attachment] ,
                  [DO_Limit] ,
                  [DO_Attachment] ,
                  [CorpLiab_Limit] ,
                  [CorpLiab_Attachment] ,
                  [EmpLiab_Limit] ,
                  [EmpLiab_Attachment] ,
                  [PensionTrust_Limit] ,
                  [PensionTrust_Attachment] ,
                  [Crime_Limit] ,
                  [Crime_Attachment] ,
                  [CurrencyCode]
                )
                SELECT     DISTINCT
                        CONVERT(VARCHAR(50), LTRIM(RTRIM(zuma.MAPORF))) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
	-- casp
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP'
                             THEN LTRIM(RTRIM(MYCO01))
                        END D_O ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP'
                             THEN LTRIM(RTRIM(MYCO02))
                        END CorpLiab ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP'
                             THEN LTRIM(RTRIM(MYC103))
                        END EmpLiab ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP'
                             THEN LTRIM(RTRIM(MYCO04))
                        END PensionTrust ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP'
                             THEN LTRIM(RTRIM(MYCO05))
                        END Crime ,
	-- casg
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASG'
                             THEN LTRIM(RTRIM(MYCO06))
                        END StatLiab ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASG'
                             THEN LTRIM(RTRIM(MYCO07))
                        END EL_Excluded ,
	-- all
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASG' THEN ISNULL(MYENU1, 0)
                        END StatLiab_Limit ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASG' THEN ISNULL(MYENU2, 0)
                        END StatLiab_Attachment ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASG' THEN ISNULL(MYENU3, 0)
                        END EL_Excluded_Limit ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASG' THEN ISNULL(MYENU4, 0)
                        END EL_Excluded_Attachment ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU1, 0)
                        END DO_Limit ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU2, 0)
                        END DO_Attachment ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU3, 0)
                        END CorpLiab_Limit ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU4, 0)
                        END CorpLiab_Attachment ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU5, 0)
                        END EmpLiab_Limit ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU6, 0)
                        END EmpLiab_Attachment ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU7, 0)
                        END PensionTrust_Limit ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU8, 0)
                        END PensionTrust_Attachment ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU9, 0)
                        END Crime_Limit ,
                        CASE WHEN COCTCO IN ( 'dlnz' )
                                  AND MYEDDC = 'dltanz'
                                  AND MAMAPC = 'CASP' THEN ISNULL(MYENU0, 0)
                        END Crime_Attachment ,
                        COOGCU CurrencyCode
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
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.CORKRS = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement zuni ON NIMANU = MAMANU
                                                              AND NIMASE = MAMASE
                                                              AND NINUCD LIKE 'DELT%'
                WHERE   1 = 1
                        AND MABRNC = 'DELT0177'
                        AND ( COCTCO IN ( 'dlnz' )
                              AND MYEDDC = 'dltanz'
                            )
                        AND COSDSQ = '001';        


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

