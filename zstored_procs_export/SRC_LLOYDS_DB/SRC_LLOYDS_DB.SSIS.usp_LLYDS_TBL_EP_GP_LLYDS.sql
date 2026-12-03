-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TBL_EP_GP_LLYDS


CREATE PROCEDURE SSIS.[usp_LLYDS_TBL_EP_GP_LLYDS]
AS 
    BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_TBL_EP_GP_LLYDS
* Parameters: None	
* Purpose:	Build common table for Lloyds Earnings. Needs to run after earnings
* Created By: rmotiani
* Created On: 02/10/2011
* Version History:
* 07/12/2012	Simon Assender	Added 'Miami Lloyds Coverholder'
*
*********************************************************************************************************/


        SET NOCOUNT ON

        DECLARE @vsPrintMessage NVARCHAR(2000)= ''

        BEGIN TRY

            EXEC etl.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_LLYDS_TBL_EP_GP_LLYDS'

/******************************************
TBL_EP_GP_Llyds

******************************************/

            IF EXISTS ( SELECT  *
                        FROM    EDW_PREPROD.dbo.sysobjects
                        WHERE   name = 'TBL_EP_GP_LLYDS' ) 
                DROP TABLE EDW_PREPROD.lloyds.TBL_EP_GP_LLYDS

            SELECT   ProductGroup ,
                    DistributionChannel ,
                    BusinessType ,
                    T2Code ,
                    T9Code ,
                    Department ,
                    OriginalCurrencyCode ,
                    PolicyNumber ,
					PolicySectionCode ,
					PolicySectionReference ,
                    PolicyStatus ,
                    InceptionEffectiveDate ,
                    ActiveDate ,
                    ExpirationDate ,
                    YOA ,
                    RiskLocationCountry ,
                    AssuredCompany ,
                    GrossWrittenPremiumOrig ,
                    GrossWrittenPremiumUSD ,
                    GrossWrittenPremiumOrigEarned ,
                    GrossWrittenPremiumUSDEarned ,
                    GrossWrittenPremiumOrigUnearned ,
                    GrossWrittenPremiumUSDUnearned ,
                    TotalDeductionsOrig ,
                    TotalDeductionsUSD ,
                    TotalDeductionsOrigEarned ,
                    TotalDeductionsUSDEarned ,
                    TotalDeductionsOrigUnearned ,
                    TotalDeductionsUSDUnearned ,
                    NetWrittenPremiumOrig ,
                    NetWrittenPremiumUSD ,
                    NetWrittenPremiumOrigEarned ,
                    NetWrittenPremiumUSDEarned ,
                    NetWrittenPremiumOrigUnearned ,
                    NetWrittenPremiumUSDUnearned ,
                    PolicySource ,
                    Branch ,
                    AccountingPeriod ,
                    AccountingDate,
					isProrata 
            INTO    EDW_PREPROD.lloyds.TBL_EP_GP_LLYDS
            FROM    SRC_LLOYDS_DB.SSIS.vw_LLYDS_TBL_EP_GP_Llyds


/*********************************
Update T2Code and T9Code
**********************************/

            UPDATE  EP_GP
            SET     T2Code = OB.T2Code ,
                    T9Code = OB.T9Code
            FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                    JOIN EDW_PREPROD.lloyds.TBL_EP_GP_LLYDS EP_GP ON OB.PolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS = EP_GP.PolicyNumber
            WHERE   EP_GP.T2Code IS NULL
                    OR EP_GP.T9Code IS NULL


/*******************************
ActiveDate
*******************************/


            UPDATE  EP_GP
            SET     ActiveDate = OB.ActiveDate
            FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                    JOIN EDW_PREPROD.lloyds.TBL_EP_GP_LLYDS EP_GP ON OB.PolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS = EP_GP.PolicyNumber
            WHERE   EP_GP.ActiveDate IS NULL


/***************************
TIRS Original Currency
****************************/
            UPDATE  EP_GP
            SET     OriginalCurrencyCode = iso.CurrencyCode
            FROM    EDW_PREPROD.lloyds.TBL_EP_GP_LLYDS EP_GP
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_PMD_CURRENCY iso ON iso.TIRS_Code COLLATE SQL_Latin1_General_CP1_CI_AS = EP_GP.OriginalCurrencyCode
            WHERE   Branch IN ( 'Lloyds', 'Miami Lloyds Coverholder', 'Lloyds China' )

/******************************
ProRata flag
******************************/

            UPDATE  EP_GP
            SET     isProrata = CASE OB.PolicyTypeCode
                                  WHEN 'RTY' THEN 1
                                  ELSE 0
                                END
            FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX OB
                    JOIN EDW_PREPROD.lloyds.TBL_EP_GP_LLYDS EP_GP ON OB.PolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS = EP_GP.PolicyNumber 

            UPDATE  EDW_PREPROD.lloyds.TBL_EP_GP_LLYDS
            SET     GrossWrittenPremiumUSDEarned = GrossWrittenPremiumOrigEarned ,
                    GrossWrittenPremiumUSDUnearned = GrossWrittenPremiumOrigUnearned ,
                    TotalDeductionsUSDEarned = TotalDeductionsOrigEarned ,
                    TotalDeductionsUSDUnearned = TotalDeductionsOrigUnearned ,
                    NetWrittenPremiumUSDEarned = NetWrittenPremiumOrigEarned ,
                    NetWrittenPremiumUSDUnearned = NetWrittenPremiumOrigUnearned
            WHERE   PolicyNumber IN ( 'P01474E12A', 'P01500D12A', 'P01501L12A',
                                      'P01502A12A' )
                    AND AccountingPeriod = '2012/06'

            UPDATE  edw_preprod.lloyds.TBL_EP_GP_LLYDS
            SET     t2code = 'INRI' ,
                    T9Code = 'C'
            WHERE   policynumber IN ( 'P01500D11A', 'P01502A11A', 'P01501L11A',
                                      'P01474E11A' );

            EXEC etl.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_LLYDS_TBL_EP_GP_LLYDS' 

        END TRY


        BEGIN CATCH
            EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH

        SET NOCOUNT OFF

    END



