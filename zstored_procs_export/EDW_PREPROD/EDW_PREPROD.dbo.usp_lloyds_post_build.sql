-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_lloyds_post_build


CREATE PROCEDURE [dbo].[usp_lloyds_post_build]
AS /*****************************************************************************
            **   Name:		dbo.usp_lloyds_post_build
            **   Desc:		Post build fixes
            **   Tables:	Multiple
            **               
            **
            **    Date:		Author:             	Description:
            **    ----------    ------------            ----------------------------
            **    2012-03-09    Neil Reilly			Lloyds only post build updates
            **    2012-05-02    Tom Quinn			Brokerage Specialty fixes post Lloyds
            **    2012-06-13	Paul Creedon		Updated cut off reporting period logic
            **    2012-07-27	Paul Creedon		Updated cut off logto include TIRS policies
            **    2012-07-27	Paul Creedon		Added FX rate fix logic
            **	  2012-07-31	Paul Creedon		Added insert for June 12 TIRS cut off policies
            **	  2012-07-31	Paul Creedon		Removed FX rate fix logic
            **	  2012-09-20	Paul Creedon		Added fix for 4 policies ICP Flags as their OB history was moved
            **	  2013-02-25	Tom Pickrell		Populate solvency_II_regulatory_key column in RS_DIRECT_CLAIM & RS_DIRECT_UNDERWRITING
            **	  2013-02-27	Tom Pickrell		Populate solvency_II_regulatory_key column in RS_RI_CLAIMS & RS_RI_ACCT
            **	  2013-03-03	Tom Pickrell		Add update stats 
            **	  2013-04-03	Tom Pickrell		Update solvency II mappping logic to convert null values to Uncoded
            **	  2013-04-07	Tom Pickrell		Temporary fix for LLoyds policies coded incorrectly in rs_direct_underwriting
            **	  2013-04-09	Tom Pickrell		Fix solvency II mappping logic on tirs where aslob = NULL
            **	  2013-04-11	Tom Pickrell		Remove solvency II mappping logic as it has it's own proc now and remove temp fix for lloyds policies
            **	  2013-05-28	Tom Pickrell		Add EXP_DATE_GEN_WARRANTIES to table EDW_PREPROD.dbo.ATT_PLCY_EDW for Openbox policies
            **	  2013-09-05	Tom Quinn			Added Broker Group Updates for Map Policy RI
            **	  2013-10-04	Tom Quinn			Policy 1952 Fixes
            **	  2013-10-29	Tom Quinn			Aviation Fixes
            **	  2014-01-05	Tom Pickrell		Update part codes in rs direct underwriting for ceded premium that went to the wrong treaty and was reversed
            **	  2014-01-08	MAS					Exclude Procede OB transactions from audit number updates
            **	  2014-13-03	Kevin Broderick		Update commission %
			** 	  4/15/2014		Tom Q				Revised ICP Logic for lloyds as per new rules from Guy Ritchie INC0149067
			** 	  4/23/2014		Tom Q				Added logic to ICP update to remove duplicates
			** 	  7/14/2014		Tom Q/Kevin B		Claims Reporting Date Fix
			** 	  8/13/2014		Tom Q/Kevin B		OB Program Indicator	
			** 	  11/10/2014	Tom Pickrell		AWAC Singapore Lloyds Delta
			** 	  11/26/2014	Kevin B				Moving records to the correct department
       	    ** 	  12/18/2014	Tom Quinn 			Updating TPA Name and Desc on Claims records from Policy
			**	  12/19/2014	Kevin B				Update claim handler, status, and close date for MAP_CLM_EDW
			**	  02/09/2015	Tom Q				SubProduct updates
			**	  02/12/2015	Tom Q				OB General Warranty Expiry Date
      **    02/16/2015  Robert Mc Gonigle  Added new fields:
      **                                    TypeOfExclusionQualifier
      **                                    TypeOfTerrorismArrangement
      **                                    BTRIAEXCLUDED
      **                                   AccuRev 1258, INC0183240, CCB #4787.						
	  **	  02/19/2015	Tom Q				ICP revisions for 2015 AR1274 INC0191380 CCB4818
	  **	  03/10/2015	Kevin B			Refactor update statement for mpd
  **    06/03/2015    Robert Mc Gonigle  Moved code into existing or new
  **                                     stored procs for easier maintenance.
  **                                     AccuRev 1454, INC0210119, CCB #5163.
  **    06/23/2015  Robert Mc Gonigle  Had to put code that effects EDW_PREPROD.dbo.MAP_CLM_EDW
  **                                   back into edw_preprod.dbo.usp_lloyds_post_build
  **                                   as the updates were ineffectual when placed in
  **                                   SRC_DRW_DB.SSIS.usp_DRW_Clm_Claims_Master,
  **                                   perhaps being overwritten later in the etl.
  **                                   AccuRev 1502, INC0214564, CCB #5229.
  **    06/30/2015  Robert Mc Gonigle  Moved exec edw_preprod.lloyds.usp_update_new_renewals
  **                                   to PKG_ETL_Lloyds_Policy_Staging.
  **                                   AccuRev 1531, INC0215914, CCB #5269.
  **
  **	08/19/2015	Kevin Broderick		Reintegrating edw_preprod.lloyds.usp_update_new_renewals
  **									as proc being executed before data is inserted.
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
                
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
        @vs_object_name VARCHAR(50) ,
        @v_summary_data_found INT = 0 ,
        @v_start_period VARCHAR(8) = '1900/01' ,
        @vs_accounting_period VARCHAR(10) ,
        @vs_cut_off_date VARCHAR(10) ,
        @vdt_current_date DATETIME ,
        @vn_accounting_period INT= 0 ,
        @vdt_accounting_date DATETIME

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

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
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

		-- broker group on Map Policy RI
                UPDATE  mpr
                SET     HIGHLVL_BRKRGRP = mb.RBGCode ,
                        HIGHLVL_BRKRGRP_NAME = mb.BrokerGroupRegion ,
                        HIGHLVL_BRKRGRP_CD = mb.RBGCode ,
                        BRKRGRP = mb.BGCode ,
                        BRKRGRP_NAME = mb.MasterBrokerGroup ,
                        BRKRGRP_CD = mb.BGCode
                FROM    EDW_PREPROD.dbo.MAP_POLICY_RI mpr
                        INNER JOIN EDW_STAGING.dbo.MAP_BROKER_GROUPS mb ON mb.BrokerCode = mpr.BRKR_CD COLLATE database_default



                UPDATE  c
                SET     dt_loss_from = dtClaim1stReported
                FROM    EDW_PREPROD..MAP_CLM_EDW c -- where c 
                        INNER JOIN ( SELECT dtClaim1stReported ,
                                            sClaimReference ,
                                            lclaimkey
                                     FROM   SRC_LLOYDS_DB..Claim
                                     WHERE  dtLossFrom IS NULL
                                   ) c2 ON c.clm_cd = 'LCL'
                                           + CAST(c2.lclaimkey AS VARCHAR(10))
                WHERE   DT_LOSS_FROM = '1900-01-01'   

-- TPA Claims Updates

                UPDATE  mce
                SET     CLAIMSTPADESC = LEFT(attp.PGM_PROGRAM_MANAGER, 40) ,
                        CLAIMSTPAID = UPPER(LEFT(attp.PGM_PROGRAM_MANAGER, 25))
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.MSTR_PLCY_CD = attp.MSTR_PLCY_CD
                        INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW mce ON mce.MSTR_PLCY_PARENT = mpd.BE_ID
                WHERE   PGM_PROGRAM_MANAGER IS NOT NULL
                        AND CLAIMSTPADESC IS NULL
                        AND MPD.POLICY_SOURCE IN ( 'Genius', 'Openbox' )

-- 20141219 KB MAP_CLM_EDW
	
                UPDATE  lkp
                SET     CLM_HNDLR_NAME = ob_handler.HandlerName ,
                        CLM_STAT_NAME = ob_status.sBureauStatus ,
                        CLAIM_CLOSED_DATE = ob_status.CLM_CLOSED_DATE
                FROM    EDW_PREPROD.dbo.MAP_CLM_EDW lkp
                        INNER JOIN ( SELECT DISTINCT
                                            clm.sClaimReference COLLATE Latin1_General_CI_AI CLM_MSTR_REF ,
                                            sNotes AS HandlerName
                                     FROM   SRC_LLOYDS_DB.dbo.ClaimNotes cn
                                            INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfClaimNote tcn ON tcn.lTypeOfClaimNoteKey = cn.lTypeOfNoteKey
                                                              AND tcn.sCode = 'CH'
                                            INNER JOIN SRC_LLOYDS_DB.dbo.Claim clm ON clm.lClaimKey = cn.lClaimKey
                                   ) ob_handler ON ob_handler.CLM_MSTR_REF = lkp.CLM_MSTR_REF
                        INNER JOIN ( SELECT cbl.lclaimkey ,
                                            CASE WHEN sBureauStatus = 'C'
                                                 THEN 'Closed'
                                                 ELSE 'Open'
                                            END sBureauStatus ,
                                            dtBureauClosed CLM_CLOSED_DATE ,
                                            clm.sClaimReference COLLATE Latin1_General_CI_AI CLM_MSTR_REF
                                     FROM   SRC_LLOYDS_DB.dbo.ClaimBureauLloyds cbl
                                            INNER JOIN SRC_LLOYDS_DB.dbo.Claim clm ON clm.lClaimKey = cbl.lclaimkey
                                   ) ob_status ON ob_status.CLM_MSTR_REF = lkp.CLM_MSTR_REF
                WHERE   lkp.CLAIM_SOURCE = 'openbox'                        

-- 20150810 KB
	
				EXEC EDW_PREPROD.lloyds.usp_update_new_renewals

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
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                                /*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
                                /*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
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



