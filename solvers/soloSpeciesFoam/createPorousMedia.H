
// Define dictionary
IOdictionary microstructureProperties
(
    IOobject
    (
        "microstructureProperties",
        runTime.constant(),
        mesh,
        IOobject::MUST_READ,
        IOobject::NO_WRITE
    )
);

// Read eps (porosity) value from the microstructureProperties directory in constant/
//dimensionedScalar("eps", dimDensity, mesh_.lookupObject<IOdictionary>("microstructureProperties"));
dimensionedScalar eps(microstructureProperties.lookup("eps"));
// Info << eps << endl;

// Read tau (tortuosity) value from the microstructureProperties directory in constant/
dimensionedScalar tau(microstructureProperties.lookup("tau"));
// Info << tau << endl;
scalar tauBrugg;
if (eps.value() == 1.0)
{
    tauBrugg = 1.0;// if porosity is 1 then there is no porous media and tau is set to any value, here one
}else
{
    tauBrugg = 1.0 / Foam::pow(eps.value(),0.5);
}

// Read permeability value (kappa) from the microstructureProperties directory in constant/
dimensionedScalar kappa(microstructureProperties.lookup("kappa"));
// Info << kappa << endl;

// Read mean fibre diameter value (df) from the microstructureProperties directory in constant/
dimensionedScalar df(microstructureProperties.lookup("df"));
// Info << df << endl;

// Read Carman-Kozeny coefficient value (kCK) from the microstructureProperties directory in constant/
dimensionedScalar kCK(microstructureProperties.lookup("kCK"));
// Info << kCK << endl;

// Read forchheimer coefficient (beta) value from the microstructureProperties directory in constant/
dimensionedScalar beta(microstructureProperties.lookup("beta"));
// Info << beta << endl;

//scalar perm = pow(df.value(),2.0) * pow(eps.value(),3.0)/(kCK.value() * pow((1.0 - eps.value()),2.0));
scalar perm;
if (eps.value()==1.0)
{
    perm = 1.0;// if porosity is 1 then there is no porous media and permeability is set to any value, here one, to avoid division by one
}else
{
    perm = Foam::pow(df.value(),2.0) * Foam::pow(eps.value(),3.0) / (16.0 * kCK.value() * Foam::pow((1.0 - eps.value()),2.0));
}
//Info << perm << endl;

// Extracting cell zone defining porous media location
const labelList& porousCells = mesh.cellZones()[0];

Info<< "Reading field pore Index (0 in channel, 1 in porous media)\n" << endl;
volScalarField poreIdx
(
    IOobject
    (
        "poreIdx",
        runTime.timeName(),
        mesh,
        IOobject::READ_IF_PRESENT,
        IOobject::AUTO_WRITE
    ),
    mesh,
    dimensionedScalar( "poreIdx", dimless, 0.0 )
);

Info<< "Reading porosity (1 in channel, eps = " << eps.value() << " in porous media)\n" << endl;
volScalarField porosity
(
     IOobject
     (
	"porosity",
	runTime.timeName(),
	mesh,
    IOobject::NO_READ,
	IOobject::AUTO_WRITE // NO_WRITE
     ),
     mesh,
     dimensionedScalar("porosity",dimless,1.0)
);

if (tau.value() == 0.0)
{
    Info<< "Reading tortuosity (1 in channel, calculated tortuosity = " << tauBrugg << " in porous media)\n" << endl;
}else
{
    Info<< "Reading tortuosity (1 in channel, tau = " << tau.value() << " in porous media)\n" << endl;
}
volScalarField tortuosity
(
     IOobject
     (
	"tortuosity",
	runTime.timeName(),
	mesh,
    IOobject::NO_READ,
	IOobject::AUTO_WRITE // NO_WRITE
     ),
     mesh,
     dimensionedScalar("tortuosity",dimless,1.0)
);

if (kappa.value() == 0.0)
{
    Info<< "Reading permeability (1 in channel, calculated permeability = " << perm << " in porous media)\n" << endl;
}else
{
    Info<< "Reading permeability (1 in channel, kappa = " << kappa.value() << " in porous media)\n" << endl;
}
volScalarField permeability
(
     IOobject
     (
	"permeability",
	runTime.timeName(),
	mesh,
    IOobject::NO_READ,
	IOobject::AUTO_WRITE // NO_WRITE
     ),
     mesh,
     dimensionedScalar("permeability",dimArea,1.0)
);

Info<< "Reading Forchheimer coefficient (1 in channel, beta = " << beta.value() << " in porous media)\n" << endl;
volScalarField forchheimerCoeff
(
    IOobject
    (
	"forchheimerCoeff",
	runTime.timeName(),
	mesh,
    IOobject::NO_READ,
	IOobject::AUTO_WRITE // NO_WRITE
    ),
    mesh,
    dimensionedScalar("forchheimerCoeff",dimless/dimLength,1.0)
);

Info<< "Calculating effectiveness factor (1 in channel, Feff in porous media)\n" << endl;
volScalarField Feff
(
     IOobject
     (
	"Feff",
	runTime.timeName(),
	mesh,
    IOobject::NO_READ,
	IOobject::AUTO_WRITE // NO_WRITE
     ),
     mesh,
     dimensionedScalar("Feff",dimless,1.0)
);

// Assigning values in porous media domain defined in toposetDict
// gradType = uniform -> comportamiento original (eps constante)
// gradType = linear  -> eps(x) continuo a traves del espesor (x perpendicular a la membrana)
const word gradType = microstructureProperties.lookupOrDefault<word>("gradType", "uniform");

if (gradType == "uniform")
{
    forAll(porousCells,i)
    {
    	porosity[porousCells[i]] = eps.value();
        if (eps.value() == 1.0)
        {
            poreIdx[porousCells[i]] = 0.0;// do nothing poreIdx should be zero everywhere if porosity is 1 everywhere
        } else
        {
            poreIdx[porousCells[i]] = 1.0;
        }
    
        if (tau.value() == 0.0)
        {
            tortuosity[porousCells[i]] = tauBrugg;
        } else
        {
            tortuosity[porousCells[i]] = tau.value();
        }

        if (kappa.value() == 0.0)
        {
            permeability[porousCells[i]] = perm;
        } else
        {
            permeability[porousCells[i]] = kappa.value();
        }
    
        if (eps.value() == 1.0)
        {
            forchheimerCoeff[porousCells[i]] = 1.0;// do nothing poreIdx should be zero everywhere if porosity is 1 everywhere
        } else
        {
            forchheimerCoeff[porousCells[i]] = beta.value();
        }

        if (eps.value() == 1.0)
        {
            Feff[porousCells[i]] = 1.0;
        } else
        {
            Feff[porousCells[i]] = porosity[porousCells[i]]/tortuosity[porousCells[i]];
        }
    
    }
}
else if (gradType == "linear")
{
    const scalar epsCanal    = microstructureProperties.get<scalar>("epsCanal");
    const scalar epsMembrana = microstructureProperties.get<scalar>("epsMembrana");
    const scalar xCanal      = microstructureProperties.get<scalar>("xCanal");
    const scalar xMembrana   = microstructureProperties.get<scalar>("xMembrana");
    const scalar nExp        = microstructureProperties.lookupOrDefault<scalar>("nExp", 1.0);

    if (xMembrana <= xCanal)
    {
        FatalErrorInFunction << "xMembrana debe ser mayor que xCanal" << exit(FatalError);
    }
    if (epsCanal <= 0.0 || epsCanal >= 1.0 || epsMembrana <= 0.0 || epsMembrana >= 1.0)
    {
        FatalErrorInFunction << "epsCanal y epsMembrana deben estar en (0,1)" << exit(FatalError);
    }

    scalar xMinCell =  GREAT;
    scalar xMaxCell = -GREAT;
    scalar epsMinCell =  GREAT;
    scalar epsMaxCell = -GREAT;

    forAll(porousCells, i)
    {
        const label celli = porousCells[i];
        const scalar xc = mesh.C()[celli].x();

        // coordenada normalizada s: 0 en el canal, 1 en la membrana
        const scalar s = Foam::max(0.0, Foam::min(1.0, (xc - xCanal)/(xMembrana - xCanal)));
        const scalar epsL = epsCanal + (epsMembrana - epsCanal)*Foam::pow(s, nExp);

        porosity[celli]  = epsL;
        poreIdx[celli]   = 1.0;
        forchheimerCoeff[celli] = beta.value();

        const scalar tauL = (tau.value() == 0.0) ? 1.0/Foam::sqrt(epsL) : tau.value();
        tortuosity[celli] = tauL;
        Feff[celli]       = epsL/tauL;

        permeability[celli] = (kappa.value() == 0.0)
            ? Foam::pow(df.value(), 2.0)*Foam::pow(epsL, 3.0)
              /(16.0*kCK.value()*Foam::pow(1.0 - epsL, 2.0))
            : kappa.value();

        xMinCell   = Foam::min(xMinCell, xc);
        xMaxCell   = Foam::max(xMaxCell, xc);
        epsMinCell = Foam::min(epsMinCell, epsL);
        epsMaxCell = Foam::max(epsMaxCell, epsL);
    }

    reduce(xMinCell,   minOp<scalar>());
    reduce(xMaxCell,   maxOp<scalar>());
    reduce(epsMinCell, minOp<scalar>());
    reduce(epsMaxCell, maxOp<scalar>());

    Info<< "Gradiente de porosidad eps(x): epsCanal = " << epsCanal
        << ", epsMembrana = " << epsMembrana << ", nExp = " << nExp << nl
        << "  zona porosa: x en [" << xMinCell << ", " << xMaxCell << "] m (centros de celda)"
        << ", dict: [" << xCanal << ", " << xMembrana << "] m" << nl
        << "  eps en celdas: min = " << epsMinCell << ", max = " << epsMaxCell << nl << endl;

    // la zona porosa (topoSetDict) debe coincidir con xCanal..xMembrana
    if (xMinCell < xCanal - SMALL || xMaxCell > xMembrana + SMALL)
    {
        FatalErrorInFunction
            << "Hay celdas porosas fuera de [xCanal, xMembrana]. Revisa topoSetDict y microstructureProperties."
            << exit(FatalError);
    }
}
else
{
    FatalErrorInFunction
        << "gradType desconocido: " << gradType << ". Usa uniform o linear." << exit(FatalError);
}

// Interpolating porosity to get values at cell faces
surfaceScalarField porosityFaces = fvc::interpolate(porosity);
surfaceScalarField tortuosityFaces = fvc::interpolate(tortuosity);
