
CREATE VIEW [dbo].[vw_Audit_Premium_To_EDW_Claims_Payments_HK]
AS
    WITH    Premium_Gross_Payments
              AS ( SELECT   LTRIM(RTRIM(cl3.claim)) + '-' + 'P' + '-'
                            + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                            + '-'
                            + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                            + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                            + LTRIM(RTRIM(cl3.trnty1)) + '-'
                            + LTRIM(RTRIM(cl3.branch)) + '-'
                            + LTRIM(RTRIM(cl3.docno)) AS claim_transaction_reference ,
                            SUM(net_d) AS Gross_Payments_Premium
                   FROM     AW_SRC.premium_hongkong.clm100 c
                            JOIN AW_SRC.premium_hongkong.clm120 cr ON c.claim = cr.claim
                            JOIN AW_SRC.premium_hongkong.clm130 cl3 ON cr.claim = cl3.claim
                                                              AND cr.clmant = cl3.clmant
                                                              AND cr.clitem = cl3.clitem
                   WHERE    c.policy NOT IN (
                            SELECT  policy
                            FROM    AW_SRC.premium_hongkong.excluded_policies )
                   GROUP BY cl3.claim ,
                            cl3.clmant ,
                            cl3.clitem ,
                            cl3.cpc_cd ,
                            cl3.trnty1 ,
                            cl3.branch ,
                            cl3.docno
                 ),
            Prepod_Gross_Payments
              AS ( SELECT   TRANSACTION_REFERENCE ,
                            SUM(CAST(TRN_AMT AS NUMERIC(17, 2))) AS Gross_Amounts_PreProd
                   FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
                   WHERE    OS_STATUS_OID = '4500538'
                            AND RI_ATTACHMENT_SEQUENCE_OI = '508699'
                            AND source_key = 7
                   GROUP BY TRANSACTION_REFERENCE
                 )
    SELECT  p.claim_transaction_reference ,
            Gross_Payments_Premium AS Gross_Payments_Premium ,
            Gross_Amounts_PreProd AS Gross_Amounts_PreProd ,
            Gross_Payments_Premium - Gross_Amounts_PreProd AS Amt_Diff_Source_PreProd
    FROM    Premium_Gross_Payments p
            LEFT JOIN Prepod_Gross_Payments e ON p.claim_transaction_reference = e.TRANSACTION_REFERENCE COLLATE Latin1_General_CI_AI

