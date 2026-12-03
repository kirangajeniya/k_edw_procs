
CREATE  VIEW tirs_insight.[raw_claimant]
AS

/**********************************************************************************
**		Name:	tirs_insight.raw_claimant
**		Desc:	Used as the source for the tirs claimants etl.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		05/23/2012		Jeff Devine		Initial version 
**
**		
**********************************************************************************/

SELECT
    ROW_NUMBER() OVER ( ORDER BY claimant ) as claimant_key,
    claimant
FROM (
    SELECT
        DISTINCT claimant
    FROM
        AW_SRC.tirs_insight.claim
    WHERE
        claimant IS NOT NULL
        AND claimant <> ''       
) sub



