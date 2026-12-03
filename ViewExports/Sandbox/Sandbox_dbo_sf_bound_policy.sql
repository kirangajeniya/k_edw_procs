CREATE VIEW dbo.sf_bound_policy
AS 
SELECT DISTINCT
        m.policyLocator
    FROM AW_SRC.socotra.modifications m WITH (NOLOCK)
         INNER JOIN AW_SRC.socotra.policyCharacteristics pc WITH (NOLOCK)
            ON pc.policyLocator = m.policyLocator
		 INNER JOIN AW_SRC.socotra.exposureCharacteristics ec ON ec.policyLocator = m.policyLocator
    WHERE m.modificationName LIKE '%policy.issue'
          AND m.issuedTimestamp != '1900-01-01 00:00:00.000'
          AND pc.broker_account != 'ALLIEDWBROK_PRDTEST';
