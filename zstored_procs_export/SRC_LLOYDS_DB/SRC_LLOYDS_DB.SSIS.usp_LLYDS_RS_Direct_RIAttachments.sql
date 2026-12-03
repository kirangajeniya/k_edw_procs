-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RS_Direct_RIAttachments


CREATE  PROCEDURE SSIS.usp_LLYDS_RS_Direct_RIAttachments
AS 
    BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RS_Direct_RIAttachments
* Parameters: None
*			
*  
* Purpose:	Populate Written RI Attachments for LLoyds Direct Policies
*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:
*********************************************************************************************************/

        SET NOCOUNT ON

        DECLARE @vsPrintMessage NVARCHAR(2000)= ''

        BEGIN TRY

            SET @vsPrintMessage = 'Deleting from RS Attachments'

            IF EXISTS ( SELECT  TOP 1 1
                        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_RIATTACHMENTS
                        WHERE   CEDED_MSTR_PLCY_OID LIKE 'L%' ) 
                BEGIN

                    DELETE  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_RIATTACHMENTS
                    WHERE   CEDED_MSTR_PLCY_OID LIKE 'L%'

                END

            SET @vsPrintMessage = 'Inserting into RS Attachments'

            INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_RIATTACHMENTS
                    ( CEDED_MSTR_PLCY_OID ,
                      DIRECT_MSTR_PLCY_OID ,
                      TRANSACTION_REFERENCE ,
                      TRANSACTION_DATE ,
                      PolicyCode ,
                      Attach_Seq ,
                      Attach_ST_DT ,
                      Attach_END_DT ,
                      END_DT1 ,
                      InactiveFlag ,
                      CESS_PER
                    )
                    SELECT  CEDED_MSTR_PLCY_OID ,
                            DIRECT_MSTR_PLCY_OID ,
                            TRANSACTION_REFERENCE ,
                            TRANSACTION_DATE ,
                            PolicyCode ,
                            Attach_Seq ,
                            Attach_ST_DT ,
                            Attach_END_DT ,
                            END_DT1 ,
                            InactiveFlag ,
                            CESS_PER
                    FROM    EDW_Staging.dbo.STG_CBE_RIAttachments_LLYDS

        END TRY

        BEGIN CATCH
            EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH

        SET NOCOUNT OFF

    END


