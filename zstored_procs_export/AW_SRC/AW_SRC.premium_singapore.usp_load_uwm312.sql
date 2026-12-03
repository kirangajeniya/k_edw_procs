-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm312


--exec aw_Src.premium_singapore.usp_load_uwm312

CREATE PROCEDURE premium_singapore.usp_load_uwm312

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm312
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  01/12/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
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


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm312_merge_output'))  
      DROP TABLE ##temp_uwm312_merge_output
    
    CREATE TABLE ##temp_uwm312_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    blok_n varchar(12) NULL,
dist_n varchar(4) NULL,
effdat date NULL,
embsur numeric(17,2) NULL,
emfac numeric(17,2) NULL,
emglc numeric(17,2) NULL,
emosur numeric(17,2) NULL,
emqs numeric(17,2) NULL,
emstat numeric(17,2) NULL,
emsur1 numeric(17,2) NULL,
emsur2 numeric(17,2) NULL,
emsur3 numeric(17,2) NULL,
emsur4 numeric(17,2) NULL,
emsur5 numeric(17,2) NULL,
prov_n varchar(4) NULL,
review bit NULL,
sibsur numeric(17,2) NULL,
sifac numeric(17,2) NULL,
siglc numeric(17,2) NULL,
siosur numeric(17,2) NULL,
siqs numeric(17,2) NULL,
sistat numeric(17,2) NULL,
sisur1 numeric(17,2) NULL,
sisur2 numeric(17,2) NULL,
sisur3 numeric(17,2) NULL,
sisur4 numeric(17,2) NULL,
sisur5 numeric(17,2) NULL,
uemfac numeric(17,2) NULL,
uemglc numeric(17,2) NULL,
uemsta numeric(17,2) NULL,
uemtts numeric(17,2) NULL,
usifac numeric(17,2) NULL,
usiglc numeric(17,2) NULL,
usista numeric(17,2) NULL,
usitts numeric(17,2) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.uwm312 target
            USING 
            ( SELECT blok_n, dist_n, effdat, embsur, emfac, emglc, emosur, emqs, emstat, emsur1, emsur2, emsur3, emsur4, emsur5, prov_n, review, sibsur, sifac, siglc, siosur, siqs, sistat, sisur1, sisur2, sisur3, sisur4, sisur5, uemfac, uemglc, uemsta, uemtts, usifac, usiglc, usista, usitts
              FROM aw_stg.premium_singapore.uwm312_Latest
            ) src
            ON ( target.prov_n = src.prov_n
             AND target.dist_n = src.dist_n
			 AND target.blok_n = src.blok_n
			 AND target.effdat = src.effdat)
            WHEN NOT MATCHED 
              THEN INSERT ( blok_n, dist_n, effdat, embsur, emfac, emglc, emosur, emqs, emstat, emsur1, emsur2, emsur3, emsur4, emsur5, prov_n, review, sibsur, sifac, siglc, siosur, siqs, sistat, sisur1, sisur2, sisur3, sisur4, sisur5, uemfac, uemglc, uemsta, uemtts, usifac, usiglc, usista, usitts
			        )
             VALUES ( src.blok_n, src.dist_n, src.effdat, src.embsur, src.emfac, src.emglc, src.emosur, src.emqs, src.emstat, src.emsur1, src.emsur2, src.emsur3, src.emsur4, src.emsur5, src.prov_n, src.review, src.sibsur, src.sifac, src.siglc, src.siosur, src.siqs, src.sistat, src.sisur1, src.sisur2, src.sisur3, src.sisur4, src.sisur5, src.uemfac, src.uemglc, src.uemsta, src.uemtts, src.usifac, src.usiglc, src.usista, src.usitts
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.blok_n = src.blok_n,
target.dist_n = src.dist_n,
target.effdat = src.effdat,
target.embsur = src.embsur,
target.emfac = src.emfac,
target.emglc = src.emglc,
target.emosur = src.emosur,
target.emqs = src.emqs,
target.emstat = src.emstat,
target.emsur1 = src.emsur1,
target.emsur2 = src.emsur2,
target.emsur3 = src.emsur3,
target.emsur4 = src.emsur4,
target.emsur5 = src.emsur5,
target.prov_n = src.prov_n,
target.review = src.review,
target.sibsur = src.sibsur,
target.sifac = src.sifac,
target.siglc = src.siglc,
target.siosur = src.siosur,
target.siqs = src.siqs,
target.sistat = src.sistat,
target.sisur1 = src.sisur1,
target.sisur2 = src.sisur2,
target.sisur3 = src.sisur3,
target.sisur4 = src.sisur4,
target.sisur5 = src.sisur5,
target.uemfac = src.uemfac,
target.uemglc = src.uemglc,
target.uemsta = src.uemsta,
target.uemtts = src.uemtts,
target.usifac = src.usifac,
target.usiglc = src.usiglc,
target.usista = src.usista,
target.usitts = src.usitts

            OUTPUT $Action Action_Out, src.blok_n, src.dist_n, src.effdat, src.embsur, src.emfac, src.emglc, src.emosur, src.emqs, src.emstat, src.emsur1, src.emsur2, src.emsur3, src.emsur4, src.emsur5, src.prov_n, src.review, src.sibsur, src.sifac, src.siglc, src.siosur, src.siqs, src.sistat, src.sisur1, src.sisur2, src.sisur3, src.sisur4, src.sisur5, src.uemfac, src.uemglc, src.uemsta, src.uemtts, src.usifac, src.usiglc, src.usista, src.usitts
            INTO ##temp_uwm312_merge_output;
 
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
                      
