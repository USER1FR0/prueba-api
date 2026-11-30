package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.service.auth.TotpService;
import dev.samstevens.totp.code.CodeGenerator;
import dev.samstevens.totp.code.CodeVerifier;
import dev.samstevens.totp.code.DefaultCodeGenerator;
import dev.samstevens.totp.code.DefaultCodeVerifier;
import dev.samstevens.totp.code.HashingAlgorithm;
import dev.samstevens.totp.exceptions.QrGenerationException;
import dev.samstevens.totp.qr.QrData;
import dev.samstevens.totp.qr.QrGenerator;
import dev.samstevens.totp.qr.ZxingPngQrGenerator;
import dev.samstevens.totp.secret.DefaultSecretGenerator;
import dev.samstevens.totp.secret.SecretGenerator;
import dev.samstevens.totp.time.SystemTimeProvider;
import dev.samstevens.totp.time.TimeProvider;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import static dev.samstevens.totp.util.Utils.getDataUriForImage;

/** Implementacion TOTP (RFC 6238) con la libreria dev.samstevens.totp. */
@Service
@Slf4j
public class TotpServiceImpl implements TotpService {

    private final String emisor;
    private final SecretGenerator secretGenerator = new DefaultSecretGenerator();
    private final TimeProvider timeProvider = new SystemTimeProvider();
    private final CodeGenerator codeGenerator = new DefaultCodeGenerator();
    private final CodeVerifier codeVerifier;

    public TotpServiceImpl(@Value("${app.totp.emisor:GestoPago}") String emisor) {
        this.emisor = emisor;
        DefaultCodeVerifier v = new DefaultCodeVerifier(codeGenerator, timeProvider);
        v.setAllowedTimePeriodDiscrepancy(1); // tolera +-30s de desfase de reloj
        this.codeVerifier = v;
    }

    @Override
    public String generarSecreto() {
        return secretGenerator.generate();
    }

    @Override
    public String otpauthUri(String correo, String secreto) {
        QrData data = qrData(correo, secreto);
        return data.getUri();
    }

    @Override
    public String qrDataUri(String correo, String secreto) {
        try {
            QrGenerator generator = new ZxingPngQrGenerator();
            byte[] imagen = generator.generate(qrData(correo, secreto));
            return getDataUriForImage(imagen, generator.getImageMimeType());
        } catch (QrGenerationException e) {
            log.error("No se pudo generar el QR TOTP: {}", e.getMessage());
            return null;
        }
    }

    @Override
    public boolean validar(String secreto, String codigo) {
        if (secreto == null || codigo == null) {
            return false;
        }
        return codeVerifier.isValidCode(secreto, codigo);
    }

    private QrData qrData(String correo, String secreto) {
        return new QrData.Builder()
                .label(correo)
                .secret(secreto)
                .issuer(emisor)
                .algorithm(HashingAlgorithm.SHA1)
                .digits(6)
                .period(30)
                .build();
    }
}
