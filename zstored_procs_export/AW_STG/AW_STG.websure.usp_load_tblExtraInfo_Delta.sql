-- Database: AW_STG
-- Schema: websure
-- Procedure: usp_load_tblExtraInfo_Delta


--exec aw_stg.websure.usp_load_tblExtraInfo_Delta

CREATE PROCEDURE websure.usp_load_tblExtraInfo_Delta

AS 

	/*****************************************************************************
	**		Name:	websure.usp_load_tblExtraInfo_Delta
	**		Desc:	Updates AW_STG.websure.tblExtraInfo with delta data.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  09/25/19	  Robert Mc Gonigle  Initial version.
  **                                   Proc for loading Websure tblExtraInfo deltas.
	**                                   WEB-248.
	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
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
    --SELECT * FROM websure.tblExtraInfo_Delta
    --SELECT * FROM websure.tblExtraInfo

    --delete the old versions of our delta records from the main websure.tblExtraInfo
    DELETE te
    FROM websure.tblExtraInfo_Delta ed
    JOIN websure.tblExtraInfo te
    ON ed.RecordID = te.RecordID

    --insert the deltas into the main table
INSERT INTO [websure].[tblExtraInfo]
           ([RecordID]
           ,[TabName]
           ,[FormName]
           ,[ExtraInfo1]
           ,[ExtraInfo2]
           ,[ExtraInfo3]
           ,[ExtraInfo4]
           ,[ExtraInfo5]
           ,[ExtraInfo6]
           ,[ExtraInfo7]
           ,[ExtraInfo8]
           ,[ExtraInfo9]
           ,[ExtraInfo10]
           ,[ExtraInfo11]
           ,[ExtraInfo12]
           ,[ExtraInfo13]
           ,[ExtraInfo14]
           ,[ExtraInfo15]
           ,[ExtraInfo16]
           ,[ExtraInfo17]
           ,[ExtraInfo18]
           ,[ExtraInfo19]
           ,[ExtraInfo20]
           ,[ExtraInfo21]
           ,[ExtraInfo22]
           ,[ExtraInfo23]
           ,[ExtraInfo24]
           ,[ExtraInfo25]
           ,[ExtraInfo26]
           ,[ExtraInfo27]
           ,[ExtraInfo28]
           ,[ExtraInfo29]
           ,[ExtraInfo30]
           ,[ExtraInfo31]
           ,[ExtraInfo32]
           ,[ExtraInfo33]
           ,[ExtraInfo34]
           ,[ExtraInfo35]
           ,[ExtraInfo36]
           ,[ExtraInfo37]
           ,[ExtraInfo38]
           ,[ExtraInfo39]
           ,[ExtraInfo40]
           ,[ExtraInfo41]
           ,[ExtraInfo42]
           ,[ExtraInfo43]
           ,[ExtraInfo44]
           ,[ExtraInfo45]
           ,[ExtraInfo46]
           ,[ExtraInfo47]
           ,[ExtraInfo48]
           ,[ExtraInfo49]
           ,[ExtraInfo50]
           ,[Rowguid]
           ,[RecordID2]
           ,[ExtraNumeric1]
           ,[ExtraNumeric2]
           ,[ExtraNumeric3]
           ,[ExtraNumeric4]
           ,[ExtraNumeric5]
           ,[ExtraNumeric6]
           ,[ExtraNumeric7]
           ,[ExtraNumeric8]
           ,[ExtraNumeric9]
           ,[ExtraNumeric10]
           ,[ExtraNumeric11]
           ,[ExtraNumeric12]
           ,[ExtraNumeric13]
           ,[ExtraNumeric14]
           ,[ExtraNumeric15]
           ,[ExtraNumeric16]
           ,[ExtraNumeric17]
           ,[ExtraNumeric18]
           ,[ExtraNumeric19]
           ,[ExtraNumeric20]
           ,[ExtraNumeric21]
           ,[ExtraNumeric22]
           ,[ExtraNumeric23]
           ,[ExtraNumeric24]
           ,[ExtraNumeric25]
           ,[ExtraNumeric26]
           ,[ExtraNumeric27]
           ,[ExtraNumeric28]
           ,[ExtraNumeric29]
           ,[ExtraNumeric30]
           ,[ExtraNumeric31]
           ,[ExtraNumeric32]
           ,[ExtraNumeric33]
           ,[ExtraNumeric34]
           ,[ExtraNumeric35]
           ,[ExtraNumeric36]
           ,[ExtraNumeric37]
           ,[ExtraNumeric38]
           ,[ExtraNumeric39]
           ,[ExtraNumeric40]
           ,[ExtraNumeric41]
           ,[ExtraNumeric42]
           ,[ExtraNumeric43]
           ,[ExtraNumeric44]
           ,[ExtraNumeric45]
           ,[ExtraNumeric46]
           ,[ExtraNumeric47]
           ,[ExtraNumeric48]
           ,[ExtraNumeric49]
           ,[ExtraNumeric50]
           ,[ExtraDate1]
           ,[ExtraDate2]
           ,[ExtraDate3]
           ,[ExtraDate4]
           ,[ExtraDate5]
           ,[ExtraDate6]
           ,[ExtraDate7]
           ,[ExtraDate8]
           ,[ExtraDate9]
           ,[ExtraDate10]
           ,[ExtraDate11]
           ,[ExtraDate12]
           ,[ExtraDate13]
           ,[ExtraDate14]
           ,[ExtraDate15]
           ,[ExtraDate16]
           ,[ExtraDate17]
           ,[ExtraDate18]
           ,[ExtraDate19]
           ,[ExtraDate20]
           ,[ExtraDate21]
           ,[ExtraDate22]
           ,[ExtraDate23]
           ,[ExtraDate24]
           ,[ExtraDate25]
           ,[ExtraDate26]
           ,[ExtraDate27]
           ,[ExtraDate28]
           ,[ExtraDate29]
           ,[ExtraDate30]
           ,[ExtraDate31]
           ,[ExtraDate32]
           ,[ExtraDate33]
           ,[ExtraDate34]
           ,[ExtraDate35]
           ,[ExtraDate36]
           ,[ExtraDate37]
           ,[ExtraDate38]
           ,[ExtraDate39]
           ,[ExtraDate40]
           ,[ExtraDate41]
           ,[ExtraDate42]
           ,[ExtraDate43]
           ,[ExtraDate44]
           ,[ExtraDate45]
           ,[ExtraDate46]
           ,[ExtraDate47]
           ,[ExtraDate48]
           ,[ExtraDate49]
           ,[ExtraDate50]
           ,[LineNumber])
  SELECT   [RecordID]
           ,[TabName]
           ,[FormName]
           ,[ExtraInfo1]
           ,[ExtraInfo2]
           ,[ExtraInfo3]
           ,[ExtraInfo4]
           ,[ExtraInfo5]
           ,[ExtraInfo6]
           ,[ExtraInfo7]
           ,[ExtraInfo8]
           ,[ExtraInfo9]
           ,[ExtraInfo10]
           ,[ExtraInfo11]
           ,[ExtraInfo12]
           ,[ExtraInfo13]
           ,[ExtraInfo14]
           ,[ExtraInfo15]
           ,[ExtraInfo16]
           ,[ExtraInfo17]
           ,[ExtraInfo18]
           ,[ExtraInfo19]
           ,[ExtraInfo20]
           ,[ExtraInfo21]
           ,[ExtraInfo22]
           ,[ExtraInfo23]
           ,[ExtraInfo24]
           ,[ExtraInfo25]
           ,[ExtraInfo26]
           ,[ExtraInfo27]
           ,[ExtraInfo28]
           ,[ExtraInfo29]
           ,[ExtraInfo30]
           ,[ExtraInfo31]
           ,[ExtraInfo32]
           ,[ExtraInfo33]
           ,[ExtraInfo34]
           ,[ExtraInfo35]
           ,[ExtraInfo36]
           ,[ExtraInfo37]
           ,[ExtraInfo38]
           ,[ExtraInfo39]
           ,[ExtraInfo40]
           ,[ExtraInfo41]
           ,[ExtraInfo42]
           ,[ExtraInfo43]
           ,[ExtraInfo44]
           ,[ExtraInfo45]
           ,[ExtraInfo46]
           ,[ExtraInfo47]
           ,[ExtraInfo48]
           ,[ExtraInfo49]
           ,[ExtraInfo50]
           ,[Rowguid]
           ,[RecordID2]
           ,[ExtraNumeric1]
           ,[ExtraNumeric2]
           ,[ExtraNumeric3]
           ,[ExtraNumeric4]
           ,[ExtraNumeric5]
           ,[ExtraNumeric6]
           ,[ExtraNumeric7]
           ,[ExtraNumeric8]
           ,[ExtraNumeric9]
           ,[ExtraNumeric10]
           ,[ExtraNumeric11]
           ,[ExtraNumeric12]
           ,[ExtraNumeric13]
           ,[ExtraNumeric14]
           ,[ExtraNumeric15]
           ,[ExtraNumeric16]
           ,[ExtraNumeric17]
           ,[ExtraNumeric18]
           ,[ExtraNumeric19]
           ,[ExtraNumeric20]
           ,[ExtraNumeric21]
           ,[ExtraNumeric22]
           ,[ExtraNumeric23]
           ,[ExtraNumeric24]
           ,[ExtraNumeric25]
           ,[ExtraNumeric26]
           ,[ExtraNumeric27]
           ,[ExtraNumeric28]
           ,[ExtraNumeric29]
           ,[ExtraNumeric30]
           ,[ExtraNumeric31]
           ,[ExtraNumeric32]
           ,[ExtraNumeric33]
           ,[ExtraNumeric34]
           ,[ExtraNumeric35]
           ,[ExtraNumeric36]
           ,[ExtraNumeric37]
           ,[ExtraNumeric38]
           ,[ExtraNumeric39]
           ,[ExtraNumeric40]
           ,[ExtraNumeric41]
           ,[ExtraNumeric42]
           ,[ExtraNumeric43]
           ,[ExtraNumeric44]
           ,[ExtraNumeric45]
           ,[ExtraNumeric46]
           ,[ExtraNumeric47]
           ,[ExtraNumeric48]
           ,[ExtraNumeric49]
           ,[ExtraNumeric50]
           ,[ExtraDate1]
           ,[ExtraDate2]
           ,[ExtraDate3]
           ,[ExtraDate4]
           ,[ExtraDate5]
           ,[ExtraDate6]
           ,[ExtraDate7]
           ,[ExtraDate8]
           ,[ExtraDate9]
           ,[ExtraDate10]
           ,[ExtraDate11]
           ,[ExtraDate12]
           ,[ExtraDate13]
           ,[ExtraDate14]
           ,[ExtraDate15]
           ,[ExtraDate16]
           ,[ExtraDate17]
           ,[ExtraDate18]
           ,[ExtraDate19]
           ,[ExtraDate20]
           ,[ExtraDate21]
           ,[ExtraDate22]
           ,[ExtraDate23]
           ,[ExtraDate24]
           ,[ExtraDate25]
           ,[ExtraDate26]
           ,[ExtraDate27]
           ,[ExtraDate28]
           ,[ExtraDate29]
           ,[ExtraDate30]
           ,[ExtraDate31]
           ,[ExtraDate32]
           ,[ExtraDate33]
           ,[ExtraDate34]
           ,[ExtraDate35]
           ,[ExtraDate36]
           ,[ExtraDate37]
           ,[ExtraDate38]
           ,[ExtraDate39]
           ,[ExtraDate40]
           ,[ExtraDate41]
           ,[ExtraDate42]
           ,[ExtraDate43]
           ,[ExtraDate44]
           ,[ExtraDate45]
           ,[ExtraDate46]
           ,[ExtraDate47]
           ,[ExtraDate48]
           ,[ExtraDate49]
           ,[ExtraDate50]
           ,[LineNumber]
FROM [websure].[tblExtraInfo_Delta]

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
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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
                      
