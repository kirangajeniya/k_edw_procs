
CREATE  VIEW openbox_insight.[raw_ceded_policy]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_ceded_policy
	**		Desc:	Used as the source for the lloyds policy etl.
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		20/04/2012		Neil Reilly		A view to present the lloyds ceded policy policy 
	**										data as it appears in the source tables.
	**		
	**********************************************************************************/


SELECT DISTINCT
        r3_n_omr , -- ceded policy key
        r3_r_uwref , -- ceded policy reference
        --r3_c_ccy , -- premium currency
        r3_d_periodfr , -- inception date
        r3_d_periodto , -- expiry date
        --r3_t_creator , -- underwriter
		r3_r_lvl , -- 1 Fac , 2 Prop
		i3_n_omr -- external policy key AKA lPolicyKey
FROM    AW_SRC.openbox_insight.r3_1_contract cp 


