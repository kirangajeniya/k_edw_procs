CREATE VIEW rs_compare
AS 	
SELECT  TRANS_REF1 ,
        REV_CD_OID ,
        FINANCIALS_EXCHANGE_RATE ,
        DIRECT_TAX ,
        BROKERAGE ,
        MISC_EXP ,
        ACQUISITIONCOST ,
        PREMIUM ,
        NETPREMIUM
FROM    ( SELECT    TRANS_REF1 ,
                    REV_CD_OID ,
                    FINANCIALS_EXCHANGE_RATE ,
                    SUM(DIRECT_TAX) AS DIRECT_TAX ,
                    SUM(BROKERAGE) AS BROKERAGE ,
                    SUM(MISC_EXP) AS MISC_EXP ,
                    SUM(ACQUISITIONCOST) AS ACQUISITIONCOST ,
                    SUM(PREMIUM) AS PREMIUM ,
                    SUM(NETPREMIUM) AS NETPREMIUM 
          FROM      ( SELECT    *
                      FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING (NOLOCK)
                      WHERE     1 = 1
                                AND LEFT(AUDIT_NBR, 2) = 'LL'
                                AND CLM_SECT_OID NOT LIKE 'L%'
                                --AND TRANS_REF1 = @section_reference
                    ) AS comp
          GROUP BY  TRANS_REF1 ,
                    rev_cd_oid ,
                    FINANCIALS_EXCHANGE_RATE
        ) AS a
WHERE   ISNUMERIC(RIGHT(RTRIM(TRANS_REF1), 1)) = 0
		AND (DIRECT_TAX + ACQUISITIONCOST + BROKERAGE + PREMIUM + MISC_EXP != 0)
