-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROCEDE_TREATYPREM


CREATE PROCEDURE dbo.usp_load_LOOKUP_PROCEDE_TREATYPREM
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROCEDE_TREATYPREM
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PROCEDE_TREATYPREM.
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PROCEDE_TREATYPREM

			/* Procede Premium Bordereau Lookups
			Tom Quinn 7-Jun-2012
			*/
			 -- LOOKUP_PROCEDE_TREATYPREM

        INSERT  EDW_PREPROD.DBO.LOOKUP_PROCEDE_TREATYPREM
                ( Policy_Number ,
                  Ceded_Policy_Number ,
                  Policy_Section_Detail_Code ,
                  Policy_Source
					
                )
                SELECT  coguda00.PLCY_NBR AS Policy_Number ,
                        coguda10.PLCY_NBR AS Ceded_Policy_Number ,
                        coguda01.PLCY_SECT_DET_CD AS Policy_Section_Detail_Code ,
                        coguda00.POLICY_SOURCE AS Policy_Source
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT coguda00 ,
                        EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW coguda01 ,
                        EDW_PREPROD.dbo.ATT_COV_EDW coguda02 ,
                        EDW_PREPROD.dbo.MAP_POLICY_RI coguda10 ,
                        EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW coguda11 ,
                        EDW_PREPROD.dbo.ATT_COV_EDW coguda12 ,
                        EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ,
                        EDW_PREPROD.WHSUSR.RS_Direct_Underwriting RS_Direct_Underwriting
                WHERE   coguda01.START_DATE <= GETDATE()
                        AND coguda01.END_DATE > GETDATE()
                        AND coguda02.START_DATE <= GETDATE()
                        AND coguda02.END_DATE > GETDATE()
                        AND coguda00.PLCY_SECT_DET = coguda01.BE_ID
                        AND coguda00.COV = coguda02.BE_ID
                        AND coguda11.START_DATE <= GETDATE()
                        AND coguda11.END_DATE > GETDATE()
                        AND coguda12.START_DATE <= GETDATE()
                        AND coguda12.END_DATE > GETDATE()
                        AND coguda10.PLCY_SECT_DET = coguda11.BE_ID
                        AND coguda10.COV = coguda12.BE_ID
                        AND NOT ATT_PLCY.ICP IS NULL
                        AND ATT_PLCY.MSTR_PLCY_CD = coguda00.MSTR_PLCY_CD
                        AND coguda00.BE_ID = RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID
                        AND coguda10.BE_ID = RS_Direct_Underwriting.CEDED_MSTR_PLCY_OID
                        AND coguda10.PLCY_NBR <> 'Uncoded'
                GROUP BY coguda00.PLCY_NBR ,
                        coguda10.PLCY_NBR ,
                        coguda01.PLCY_SECT_DET_CD ,
                        coguda00.POLICY_SOURCE
					--MAS12/05/2013 - commented
					--HAVING  SUM(RS_Direct_Underwriting.CEDEDPREMIUMUSD) <> 0 OR SUM(RS_Direct_Underwriting.DRW_SUBJECT_PREMIUM_USD) <> 0

						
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

