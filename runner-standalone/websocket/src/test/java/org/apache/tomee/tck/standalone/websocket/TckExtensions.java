/*
 * Licensed to the Apache Software Foundation (ASF) under one or more
 * contributor license agreements.  See the NOTICE file distributed with
 * this work for additional information regarding copyright ownership.
 * The ASF licenses this file to You under the Apache License, Version 2.0.
 */
package org.apache.tomee.tck.standalone.websocket;

import jakarta.websocket.Extension;
import org.apache.tomcat.websocket.MessagePart;
import org.apache.tomcat.websocket.Transformation;
import org.apache.tomcat.websocket.TransformationFactory;
import org.apache.tomcat.websocket.TransformationResult;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.util.List;

/**
 * Registers the extensions the WebSocket TCK negotiates (ext1, ext2 and the configurator test's
 * firstExtName, secondExtName, thirdExtName) with Tomcat's WebSocket implementation. Tomcat only
 * offers and accepts extensions it has a transformation for; the TCK's extensions carry no
 * behavior, so each one is a no-op that hands the data to the next transformation. Tomcat's own
 * TCK runner does the same (apache/tomcat-tck, TomcatWebSocketTckConfiguration).
 *
 * <p>Registering them with the client container in the test JVM is enough: the client only
 * requests extensions it knows, so without them the server never sees the TCK's extensions.
 */
final class TckExtensions {

    private static final List<String> NAMES = List.of("ext1", "ext2", "firstExtName", "secondExtName", "thirdExtName");

    private TckExtensions() {
    }

    static void register() {
        for (final String name : NAMES) {
            TransformationFactory.getInstance().registerExtension(name, (preferences, isServer) -> new NoOp(name));
        }
    }

    private static final class NoOp implements Transformation {

        private final String name;
        private Transformation next;

        private NoOp(final String name) {
            this.name = name;
        }

        @Override
        public void setNext(final Transformation t) {
            if (next == null) {
                next = t;
            } else {
                next.setNext(t);
            }
        }

        @Override
        public boolean validateRsvBits(final int i) {
            return next == null || next.validateRsvBits(i);
        }

        @Override
        public boolean validateRsv(final int rsv, final byte opCode) {
            return next == null || next.validateRsv(rsv, opCode);
        }

        @Override
        public Extension getExtensionResponse() {
            return new Extension() {
                @Override
                public String getName() {
                    return name;
                }

                @Override
                public List<Parameter> getParameters() {
                    return List.of();
                }
            };
        }

        @Override
        public TransformationResult getMoreData(final byte opCode, final boolean fin, final int rsv,
                                                final ByteBuffer dest) throws IOException {
            return next.getMoreData(opCode, fin, rsv, dest);
        }

        @Override
        public List<MessagePart> sendMessagePart(final List<MessagePart> messageParts) throws IOException {
            return next.sendMessagePart(messageParts);
        }

        @Override
        public void close() {
            next.close();
        }
    }
}
